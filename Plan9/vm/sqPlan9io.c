/*
 * Squeak IO function implementations for Plan9.
 *
 * Author: Alex Franchuk (alex.franchuk@gmail.com)
 *
 * HyperPlan9 changes (dvse/squeak, branch hyperplan9):
 *  - -headless (sqPlan9main.c): no display, mouse, keyboard or cursor; the screen is 1024x768.
 *  - The display is one XRGB32 image the size of Squeak's Display, kept between updates:
 *    a 32-bit Form is that format byte for byte, so updates copy rows, with no per-pixel
 *    conversion, no per-update allocimage and no mask.
 *  - Input comes from one proc blocked in alt() on the mouse, resize and keyboard channels
 *    (32 KB stack) instead of a 10 ms poll with a 2 KB stack. A resize is applied on the
 *    interpreter's side (getwindow is not safe from the input proc), and Squeak sees the new
 *    size through ioScreenSize.
 *  - Idling sleeps (up to 10 ms) instead of yield(), which returned at once and kept a core
 *    busy while the image did nothing.
 */

#include "sq.h"
#include "p9iface.h"

#define _PLAN9_SOURCE

#define EVT_BUFFER_SIZE 256
#define HEADLESS_W 1024
#define HEADLESS_H 768

#include <draw.h>
#include <cursor.h>
#include <stdio.h>
#include <thread.h>
#include <mouse.h>
#include <keyboard.h>

extern int sqHeadless;
static Image          *dispimg;	/* the Display's pixels, XRGB32, kept between updates */
static uchar          *rowbuf;	/* the damaged rectangle's rows, packed for loadimage */
static long           nrowbuf;
static volatile int   resized;	/* set by the input proc, applied by the interpreter */
static int            fullupdate;	/* redraw everything at the next event check */
static Point          origin;	/* screen->r.min, read by the input proc */

static vlong          start_time;
static Point          mouse_position;
static int            mouse_button_state = 0;
static sqInputEvent   evts[EVT_BUFFER_SIZE];
static QLock 		  evt_buf_lock;
static int 			  evts_start = 0,
					  evts_end = 0;
static int            disp_prev_width,
					  disp_prev_height,
					  disp_prev_x,
					  disp_prev_y;
static int            eventThreadID = -1;
static Mousectl       *mousectl = NULL;
static Keyboardctl    *keyboardctl = NULL;

/**
 * @brief Convert unix time to Squeak time
 *
 * @param unixTime to to convert
 *
 * @return the time according to Squeak!
 */
time_t convertToSqueakTime(time_t unixTime)
{
	//Account for timezone
	unixTime += localtime(unixTime)->tzoff;
	/* Squeak epoch is Jan 1, 1901.  Unix epoch is Jan 1, 1970: 17 leap years
		and 52 non-leap years later than Squeak. */
	return unixTime + ((52*365UL + 17*366UL) * 24*60*60UL);
}

int timeInit(void) {
	start_time = nsec();
	return 0;
}

int ioInit(void) {
	if (sqHeadless)
		return 0;
	origin = screen->r.min;
	mousectl = initmouse(NULL, screen);
	keyboardctl = initkeyboard(NULL);
	ctlkeyboard(keyboardctl, "rawon");
	return 0;
}

void ioDestroy(void) {
	if (eventThreadID != -1) {
		threadkill(eventThreadID);
	}
	if (sqHeadless)
		return;
	closemouse(mousectl);
	closekeyboard(keyboardctl);
}

/* Time */
sqInt ioMSecs(void) {
	vlong now = nsec();
	return (now - start_time)/1000000;
}

sqInt ioMicroMSecs(void) {
	return ioMSecs();
}

sqInt ioSeconds(void) {
	return (sqInt)convertToSqueakTime(time(NULL));
}

/* Miscellaneous */
sqInt ioBeep(void) {
	printf("beep\n");
	return 0;
}

sqInt ioExit(void) {
	return ioExitWithErrorCode(0);
}

sqInt ioExitWithErrorCode(int code) {
	threadexitsall(code ? "error" : nil);
	return 0;
}

static int lastInterruptCheck = 0;
sqInt setInterruptCheckCounter(sqInt value);

sqInt getNextWakeupTick(void);

sqInt ioRelinquishProcessorForMicroseconds(sqInt microSeconds) {
	long ms = microSeconds / 1000;
	int now, wake;

	/* the idle process asks for ~1 ms at a time; input and async reads signal semaphores
	   from other procs, so a short sleep only delays them by that much */
	if (ms < 1)
		ms = 1;
	if (ms > 10)
		ms = 10;
	/* The interpreter looks at its timer (the next Delay to expire) only in an interrupt
	   check, and the idle loop runs too few bytecodes to reach one by counting. So do not
	   sleep past the timer, and ask for a check as soon as it is due: without this a Delay
	   waited up to 40 ms too long, and Morphic (which waits 20 ms between cycles) ran at
	   about 22 cycles a second. */
	now = ioMSecs() & 0x1FFFFFFF;	/* (MillisecondClockMask) */
	wake = getNextWakeupTick();
	if (wake != 0) {
		if (wake <= now) {
			setInterruptCheckCounter(-1000);
			lastInterruptCheck = now;
			return 0;
		}
		if (wake - now < ms)
			ms = wake - now;
	}
	sleep(ms);
	now = ioMSecs() & 0x1FFFFFFF;
	if ((wake != 0 && now >= wake)
	|| now - lastInterruptCheck > (1000/25) || now < lastInterruptCheck) {
		/* (else: avoid thrashing intr checks from the 1 ms loop in the idle proc) */
		setInterruptCheckCounter(-1000);	/* ensure timely poll for semaphore activity */
		lastInterruptCheck = now;
	}
	return 0;
}

sqInt ioDisablePowerManager(sqInt disableIfNonZero) {
	return true;
}

/* Display */
sqInt ioForceDisplayUpdate(void) {
	if (sqHeadless)
		return true;
	flushimage(display,1);
	return true;
}

sqInt ioFormPrint(sqInt bitsAddr, sqInt width, sqInt height, sqInt depth,
		  double hScale, double vScale, sqInt landscapeFlag) {
	return 0;
}

sqInt ioSetFullScreen(sqInt fullScreen) {
	if (sqHeadless)
		return 0;
	if (fullScreen) {
		ushort w = screen->r.max.x - screen->r.min.x;
		ushort h = screen->r.max.y - screen->r.min.y;
		disp_prev_x = screen->r.min.x;
		disp_prev_y = screen->r.min.y;
		disp_prev_width = w;
		disp_prev_height = h;
	}
	else {
		positionWindow(disp_prev_x, disp_prev_y);
	}
	return ioSetDisplayMode(disp_prev_width, disp_prev_height, screen->depth, fullScreen);
}

/* Apply a resize the input proc saw: reattach to the window, redraw at the next event check. */
static void applyresize(void) {
	if (!resized)
		return;
	resized = 0;
	if (getwindow(display, Refnone) < 0)
		return;
	origin = screen->r.min;
	fullupdate = 1;
}

sqInt ioScreenSize(void) {
	if (sqHeadless)
		return (HEADLESS_W<<16)|HEADLESS_H;
	applyresize();
	ushort w = screen->r.max.x - screen->r.min.x;
	ushort h = screen->r.max.y - screen->r.min.y;
	return (w<<16)|h;
}

sqInt ioScreenDepth(void) {
	return 32;
}

sqInt ioSetCursor(sqInt cursorBitsIndex, sqInt offsetX, sqInt offsetY) {
	uchar* cursorBits = (uchar*)pointerForOop(cursorBitsIndex);
	int i;
	Cursor c;

	if (sqHeadless)
		return 0;
	c.offset.x = offsetX;
	c.offset.y = offsetY;
	for (i = 0; i < 16; i++) {
		c.clr[i*2] = 0;
		c.clr[i*2+1] = 0;
		c.set[i*2] = cursorBits[i*4+3];
		c.set[i*2+1] = cursorBits[i*4+2];
	}
	setcursor(mousectl, &c);
	return 0;
}

sqInt ioSetCursorWithMask(sqInt cursorBitsIndex, sqInt cursorMaskIndex, sqInt offsetX, sqInt offsetY) {
	uchar* cursorBits = (uchar*)pointerForOop(cursorBitsIndex);
	uchar* maskBits = (uchar*)pointerForOop(cursorMaskIndex);
	int i;
	Cursor c;

	if (sqHeadless)
		return 0;
	c.offset.x = offsetX;
	c.offset.y = offsetY;
	for (i = 0; i < 16; i++) {
		c.clr[i*2] = (~cursorBits[i*4+3] & maskBits[i*4+3]);
		c.clr[i*2+1] = (~cursorBits[i*4+2] & maskBits[i*4+2]);
		c.set[i*2] = cursorBits[i*4+3];
		c.set[i*2+1] = cursorBits[i*4+2];
	}
	setcursor(mousectl, &c);
	return 0;
}

sqInt ioSetCursorARGB(sqInt cursorBitsIndex, sqInt extentX, sqInt extentY, sqInt offsetX, sqInt offsetY) {
	//Not supported in Plan9
	return 0;
}

sqInt ioShowDisplay(sqInt dispBitsIndex, sqInt width, sqInt height, sqInt depth,
		    sqInt affectedL, sqInt affectedR, sqInt affectedT, sqInt affectedB) {
	Rectangle r, dr;
	uchar *bits, *p;
	long rw, need;
	int y;

	if (sqHeadless)
		return 0;
	if (depth != 32)	/* ioHasDisplayDepth answers 32 only */
		return -1;
	if (affectedL < 0) affectedL = 0;
	if (affectedT < 0) affectedT = 0;
	if (affectedR > width) affectedR = width;
	if (affectedB > height) affectedB = height;
	if (affectedR <= affectedL || affectedB <= affectedT)
		return 0;

	if (dispimg == nil || Dx(dispimg->r) != width || Dy(dispimg->r) != height) {
		if (dispimg != nil)
			freeimage(dispimg);
		dispimg = allocimage(display, Rect(0, 0, width, height), XRGB32, 0, DNofill);
		if (dispimg == nil)
			return -1;
	}

	r = Rect(affectedL, affectedT, affectedR, affectedB);
	rw = Dx(r) * 4;
	bits = (uchar*)pointerForOop(dispBitsIndex);
	if (Dx(r) == width) {
		/* whole rows: the Form's memory is already the image's layout */
		loadimage(dispimg, r, bits + (long)affectedT * width * 4, rw * Dy(r));
	} else {
		need = rw * Dy(r);
		if (need > nrowbuf) {
			free(rowbuf);
			if ((rowbuf = malloc(need)) == nil) {
				nrowbuf = 0;
				return -1;
			}
			nrowbuf = need;
		}
		p = rowbuf;
		for (y = affectedT; y < affectedB; y++, p += rw)
			memmove(p, bits + ((long)y * width + affectedL) * 4, rw);
		loadimage(dispimg, r, rowbuf, need);
	}
	dr = rectaddpt(r, screen->r.min);
	draw(screen, dr, dispimg, nil, r.min);
	return 0;
}

sqInt ioHasDisplayDepth(sqInt depth) {
	if (depth == 32)
		return 1;
	else return 0;
}

sqInt ioSetDisplayMode(sqInt width, sqInt height, sqInt depth, sqInt fullscreenFlag) {
	if (fullscreenFlag) {
		Rectangle ssize = display->image->r;
		positionWindow(ssize.min.x,ssize.min.y);
		width = ssize.max.x - ssize.min.x - 1;
		height = ssize.max.y - ssize.min.y - 1;
	}
	resizeWindow(width,height);
	return 0;
}

/* Mouse/Keyboard */
sqInt ioGetButtonState(void) {
	int left = mouse_button_state & 1;
	int middle = (mouse_button_state & 2) >> 1;
	int right = (mouse_button_state & 4) >> 2;
	return RedButtonBit*left | YellowButtonBit*middle | BlueButtonBit*right;
}

sqInt ioMousePoint(void) {
	return ((mouse_position.x & 0xFFFF) << 16) | (mouse_position.y & 0xFFFF);
}

sqInt ioGetKeystroke(void) {
	int k = evts_start;
	while (k != evts_end) {
		if (evts[k].type == EventTypeKeyboard) {
			evts_start = (k+1) % EVT_BUFFER_SIZE;
			return ((sqKeyboardEvent)evts[k]).charCode;
		}
		k = (k+1) % EVT_BUFFER_SIZE;
	}
	return 0;
}

sqInt ioPeekKeystroke(void) {
	int k = evts_start;
	while (k != evts_end) {
		if (evts[k].type == EventTypeKeyboard) {
			return ((sqKeyboardEvent)evts[k]).charCode;
		}
		k = (k+1) % EVT_BUFFER_SIZE;
	}
	return 0;
}

/* Return 1 if values were set, or 0 if no charcode could be made */
static int splitRune(int rune, int* charCode, int* modifiers) {
	static int escapeNext = 0;
	*modifiers = 0;

	if (escapeNext) {
		*modifiers |= CommandKeyBit;
		escapeNext = 0;
	}
	//Escape key, next character should be Command-(key)
	else if (rune == 0x1) {
		escapeNext = 1;
		return 0;
	}

	*charCode = rune;
	return 1;
}

static int p9toSqueakKey(int charcode) {
	switch (charcode) {
		case '\n':
			return '\r';
		case 61453:
			return 1; //Home
		case 61454:
			return 30; //Up
		case 61455:
			return 11; //Page up
		case 61457:
			return 28; //Left
		case 61458:
			return 29; //Right
		case 61459:
			return 12; //Page down
		case 61460:
			return 5; //Insert
		case 61464:
			return 4; //End
		case 63488:
			return 31; //Down
		default:
			return charcode;
	}
}

static int inputSemaphore;

static void queueMouse(Mouse *m) {
	mouse_position.x = m->xy.x - origin.x;
	mouse_position.y = m->xy.y - origin.y;
	mouse_button_state = m->buttons;
	qlock(&evt_buf_lock);
	if ((evts_end+2)%EVT_BUFFER_SIZE != evts_start) {
		sqMouseEvent* evt = (sqMouseEvent*)&evts[evts_end++];
		evts_end %= EVT_BUFFER_SIZE;
		evt->type = EventTypeMouse;
		evt->timeStamp = ioMSecs();
		evt->x = mouse_position.x;
		evt->y = mouse_position.y;
		evt->buttons = ioGetButtonState();
		evt->modifiers = 0;
		evt->reserved1 = evt->windowIndex = 0;
	}
	qunlock(&evt_buf_lock);
}

static int queueKey(Rune rune) {
	int charCode, modifiers;

	if (!splitRune(rune, &charCode, &modifiers))
		return 0;
	qlock(&evt_buf_lock);
	if ((evts_end+2)%EVT_BUFFER_SIZE != evts_start) {
		sqKeyboardEvent* evt = (sqKeyboardEvent*)&evts[evts_end++];
		evts_end %= EVT_BUFFER_SIZE;
		evt->type = EventTypeKeyboard;
		evt->timeStamp = ioMSecs();
		evt->pressCode = EventKeyChar;
		evt->charCode = p9toSqueakKey(charCode);
		evt->modifiers = modifiers;
		evt->reserved1 = evt->windowIndex = 0;
	}
	qunlock(&evt_buf_lock);
	return 1;
}

/* The input proc: block until the mouse, a resize or a key, queue it, wake the image. */
void eventThread(void* data) {
	Mouse mouse;
	Rune rune;
	Alt a[] = {
		{nil, &mouse, CHANRCV},
		{nil, nil, CHANRCV},
		{nil, &rune, CHANRCV},
		{nil, nil, CHANEND},
	};

	USED(data);
	a[0].c = mousectl->c;
	a[1].c = mousectl->resizec;
	a[2].c = keyboardctl->c;
	for (;;) {
		switch (alt(a)) {
		case 0:
			queueMouse(&mouse);
			break;
		case 1:
			resized = 1;
			break;
		case 2:
			if (!queueKey(rune))
				continue;
			break;
		default:
			continue;
		}
		if (inputSemaphore)
			signalSemaphoreWithIndex(inputSemaphore);
	}
}

/* Without the input proc (no input semaphore yet), drain the channels here. */
static void pollEvents(void) {
	Mouse mouse;
	Rune rune;

	while (nbrecv(mousectl->c, &mouse))
		queueMouse(&mouse);
	if (nbrecv(mousectl->resizec, nil))
		resized = 1;
	while (nbrecv(keyboardctl->c, &rune))
		queueKey(rune);
}

sqInt ioProcessEvents(void) {
	if (sqHeadless)
		return 0;
	if (eventThreadID == -1)
		pollEvents();
	applyresize();
	if (fullupdate) {
		fullupdate = 0;
		fullDisplayUpdate();
	}
	return 0;
}

sqInt ioSetInputSemaphore(sqInt semaIndex) {
	if (semaIndex == 0) {
		success(0);
	}
	else {
		inputSemaphore = semaIndex;
		if (!sqHeadless && eventThreadID == -1)
			eventThreadID = proccreate(eventThread, nil, 32*1024);
	}
	return true;
}

sqInt ioGetNextEvent(sqInputEvent *evt) {
	qlock(&evt_buf_lock);
	if (evts_start == evts_end) {
		qunlock(&evt_buf_lock);
		ioProcessEvents();
		qlock(&evt_buf_lock);
	}

	if (evts_start != evts_end) {
		memcpy(evt, &evts[evts_start++], sizeof(sqInputEvent));
		evts_start %= EVT_BUFFER_SIZE;
		qunlock(&evt_buf_lock);
		return true;
	}
	qunlock(&evt_buf_lock);
	return false;
}

