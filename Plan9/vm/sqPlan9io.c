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
 *  - The keyboard is /dev/kbd (rio's per-window one, or kbdfs's), which says which keys are
 *    down as well as which character they made. So Ctrl is Squeak's Command key: Ctrl-D does
 *    it, Ctrl-P prints it, Ctrl-S accepts, Ctrl-C/V/X/Z copy, paste, cut and undo, Ctrl-.
 *    interrupts; with Shift the capital letter's command. Tab, Enter, Backspace and Esc stay
 *    themselves, since the key that is down tells Ctrl-I from Tab. Shift reaches Squeak with
 *    the cursor keys and the mouse (to extend a selection). Ctrl with button 1 is button 2,
 *    the pane's menu, for a mouse or a trackpad without one: the VM makes the button, since
 *    the image would take a click with Ctrl for Morphic's own menu of the morph and one with
 *    Command for button 3, the halo. The mouse wheel scrolls as it does under other VMs (Ctrl
 *    with the up or down arrow). Alt is left alone: it is Plan 9's compose key
 *    and the window manager's. Without /dev/kbd the characters come from /dev/cons, and every
 *    control character but backspace, tab, newline and return is taken for its Ctrl chord.
 *    (Before, Ctrl-A was a prefix that made the next key a Command key.)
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
static Keyboardctl    *keyboardctl = NULL;	/* /dev/cons, when there is no /dev/kbd */

typedef struct Key Key;
struct Key {
	int code;	/* the key, as Plan 9 names it: a rune */
	int mods;	/* Squeak's modifier bits */
};

static int            kbdfd = -1;	/* /dev/kbd */
static Channel        *keyc;	/* of Key: what kbdproc made of /dev/kbd */
static volatile int   mousemods;	/* modifier bits for mouse events, as the keys are held now */
static volatile int   ctlheld;	/* Ctrl is down */
static int            rawbuttons;	/* the buttons as the mouse last gave them */
static int            ctlclick;	/* button 1 went down with Ctrl: it is button 2 until it is up */

static void kbdproc(void*);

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
	if (mousectl == NULL)
		return -1;
	kbdfd = open("/dev/kbd", OREAD);
	if (kbdfd >= 0 && (keyc = chancreate(sizeof(Key), 32)) != nil) {
		proccreate(kbdproc, nil, 32*1024);
		return 0;
	}
	if (kbdfd >= 0) {
		close(kbdfd);
		kbdfd = -1;
	}
	keyboardctl = initkeyboard(NULL);
	if (keyboardctl == NULL)
		return -1;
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
	if (keyboardctl != NULL)
		closekeyboard(keyboardctl);
	if (kbdfd >= 0)
		close(kbdfd);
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

sqInt setInterruptCheckCounter(sqInt value);
sqInt getNextWakeupTick(void);
sqInt hasPendingExternalSemaphores(void);

static QLock idlelk;
static Rendez idler;
static Rendez timerr;
static volatile int idlesleeping = 0;
static volatile int idlewoken = 0;
static volatile vlong idledl = 0;
static volatile int timersleeping = 0;
static volatile vlong timercurdl = 0;
static volatile int timerpid = -1;
static int timerstarted = 0;

/* Wake the sleeping interpreter proc immediately on input, async 9P, or socket activity. */
void ioWakeIdle(void) {
	idlewoken = 1;
	if (!timerstarted || !idlesleeping)
		return;
	qlock(&idlelk);
	if (idlesleeping)
		rwakeup(&idler);
	qunlock(&idlelk);
}

/* Single persistent timer proc: sleeps with 1 ms kernel resolution until idledl,
   waking the interpreter proc via idler. Interrupted cleanly by libthread's
   built-in "threadint" note if an earlier deadline arrives while sleeping. */
static void idletimerproc(void *arg) {
	vlong now, dl;
	long rem;

	USED(arg);
	threadsetname("squeak timer");
	timerpid = getpid();
	for (;;) {
		qlock(&idlelk);
		while (!idlesleeping || idledl == 0)
			rsleep(&timerr);
		dl = idledl;
		now = nsec();
		if (now >= dl) {
			idlewoken = 1;
			idledl = 0;
			rwakeup(&idler);
			qunlock(&idlelk);
			continue;
		}
		rem = (long)((dl - now + 999999LL) / 1000000LL);
		if (rem < 1)
			rem = 1;
		timercurdl = dl;
		timersleeping = 1;
		qunlock(&idlelk);

		sleep(rem);

		qlock(&idlelk);
		timersleeping = 0;
		timercurdl = 0;
		if (idlesleeping && idledl != 0 && nsec() >= idledl) {
			idlewoken = 1;
			idledl = 0;
			rwakeup(&idler);
		}
		qunlock(&idlelk);
	}
}

#ifdef __wasm__
extern int p9PollAsyncReaders(void);
extern int p9HasAsyncReaders(void);
#endif

sqInt ioRelinquishProcessorForMicroseconds(sqInt microSeconds) {
	vlong now_ns;
	int now, wake, diff;
	long ms;

	USED(microSeconds);
	/* The idle process passes 1000 us (1 ms) in a loop, which used to call sleep(1)
	   1,000 times/sec and pin CPU load at 100%. Instead sleep all the way to the
	   next Squeak Delay (up to 500 ms), while ioWakeIdle() wakes us immediately on
	   any mouse/keyboard/resize event or async 9P/socket semaphore signal. */
#ifdef __wasm__
	if (p9PollAsyncReaders()) {
		setInterruptCheckCounter(-1000);
		return 0;
	}
#endif
	if (hasPendingExternalSemaphores() || resized) {
		setInterruptCheckCounter(-1000);
		return 0;
	}
	now_ns = nsec();
	now = (int)(((now_ns - start_time) / 1000000LL) & 0x1FFFFFFF);	/* (MillisecondClockMask) */
	wake = getNextWakeupTick();
	if (wake != 0) {
		diff = (wake - now) & 0x1FFFFFFF;
		if (diff == 0 || diff >= 0x10000000) {
			setInterruptCheckCounter(-1000);
			return 0;
		}
		ms = diff;
		if (ms > 500)
			ms = 500;
	} else {
		ms = 200;
	}

#ifdef __wasm__
	/* On wasm32 AC (>16 MiB heap), RFMEM shared-memory child procs (proccreate)
	   are unavailable; sleep directly in the kernel (short cap when async 9P/pipe
	   readers are active) and poll async readers on wakeup. */
	if (p9HasAsyncReaders() && ms > 15)
		ms = 15;
	sleep(ms);
	p9PollAsyncReaders();
	setInterruptCheckCounter(-1000);
	return 0;
#else
	if (!timerstarted) {
		idler.l = &idlelk;
		timerr.l = &idlelk;
		timerstarted = 1;
		if (proccreate(idletimerproc, nil, 16*1024) < 0)
			timerstarted = -1;
	}
	if (timerstarted < 0) {
		sleep(ms);
		setInterruptCheckCounter(-1000);
		return 0;
	}

	qlock(&idlelk);
	idlewoken = 0;
	idlesleeping = 1;
	if (hasPendingExternalSemaphores() || resized) {
		idlesleeping = 0;
		qunlock(&idlelk);
		setInterruptCheckCounter(-1000);
		return 0;
	}
	idledl = now_ns + (vlong)ms * 1000000LL;
	if (timersleeping && timercurdl > idledl && timerpid > 0)
		postnote(PNPROC, timerpid, "threadint");
	rwakeup(&timerr);
	while (!idlewoken)
		rsleep(&idler);
	idlesleeping = 0;
	idledl = 0;
	qunlock(&idlelk);

	setInterruptCheckCounter(-1000);
	return 0;
#endif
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
			return ((sqKeyboardEvent*)&evts[k])->charCode;
		}
		k = (k+1) % EVT_BUFFER_SIZE;
	}
	return 0;
}

sqInt ioPeekKeystroke(void) {
	int k = evts_start;
	while (k != evts_end) {
		if (evts[k].type == EventTypeKeyboard) {
			return ((sqKeyboardEvent*)&evts[k])->charCode;
		}
		k = (k+1) % EVT_BUFFER_SIZE;
	}
	return 0;
}

/*
 * A character from /dev/kbd, with the keys that were down when it was made. Ctrl with a letter
 * arrives as the control character (kbdfs's ctl map): if the letter's own key is down it is a
 * chord, and Squeak gets the letter with the Command bit; if not, the character came from its
 * own key (Tab, Enter, Backspace) and stays what it is.
 */
static Key chordKey(Rune r, Rune *held, int nheld, int shift, int ctl) {
	Key k;
	int i, letter;

	k.code = r;
	k.mods = shift ? ShiftKeyBit : 0;
	if (!ctl)
		return k;
	if (r >= 1 && r <= 26) {
		letter = 'a' + r - 1;
		for (i = 0; i < nheld; i++)
			if (held[i] == letter || held[i] == letter - ('a' - 'A')) {
				k.code = shift ? letter - ('a' - 'A') : letter;
				k.mods |= CommandKeyBit;
				return k;
			}
		k.mods |= CtrlKeyBit;
	} else if (r > ' ' && r < 0x7F)
		k.mods |= CommandKeyBit;	/* Ctrl-. interrupts, Ctrl-1 ... */
	else
		k.mods |= CtrlKeyBit;	/* Ctrl with a cursor key moves by words */
	return k;
}

/* A character from /dev/cons: all that is known is the character. */
static Key consKey(Rune r) {
	Key k;

	k.code = r;
	k.mods = 0;
	if (r >= 1 && r <= 26 && r != '\b' && r != '\t' && r != '\n' && r != '\r') {
		k.code = 'a' + r - 1;
		k.mods = CommandKeyBit;
	}
	return k;
}

/* Squeak's code for a key; 0 for the keys it has no use for (function keys, modifiers). */
static int p9toSqueakKey(int charcode) {
	switch (charcode) {
		case '\n':
			return '\r';
		case Khome:
			return 1;
		case Kup:
			return 30;
		case Kpgup:
			return 11;
		case Kleft:
			return 28;
		case Kright:
			return 29;
		case Kpgdown:
			return 12;
		case Kins:
			return 5;
		case Kend:
			return 4;
		case Kdown:
			return 31;
		default:
			if (charcode >= KF && charcode < KF + 0x1000)
				return 0;	/* Plan 9's private runes for keys */
			return charcode;
	}
}

static int inputSemaphore;

static void queueKey(Key *k) {
	int code;

	code = p9toSqueakKey(k->code);
	if (code == 0)
		return;
	qlock(&evt_buf_lock);
	if ((evts_end+2)%EVT_BUFFER_SIZE != evts_start) {
		sqKeyboardEvent* evt = (sqKeyboardEvent*)&evts[evts_end++];
		evts_end %= EVT_BUFFER_SIZE;
		evt->type = EventTypeKeyboard;
		evt->timeStamp = ioMSecs();
		evt->pressCode = EventKeyChar;
		evt->charCode = code;
		evt->modifiers = k->mods;
		evt->utf32Code = code;
		evt->reserved1 = evt->windowIndex = 0;
	}
	qunlock(&evt_buf_lock);
}

static void queueMouse(Mouse *m) {
	Key wheel;
	int b;

	mouse_position.x = m->xy.x - origin.x;
	mouse_position.y = m->xy.y - origin.y;
	b = m->buttons & 7;
	if (b == 0)
		ctlclick = 0;
	else if (b == 1 && rawbuttons == 0 && ctlheld)
		ctlclick = 1;
	rawbuttons = b;
	if (ctlclick && b == 1)
		b = 2;
	mouse_button_state = b;
	if (m->buttons & (8|16)) {
		/* the wheel: Squeak scrolls the pane on Ctrl with the up or down arrow */
		wheel.code = (m->buttons & 8) ? Kup : Kdown;
		wheel.mods = CtrlKeyBit;
		queueKey(&wheel);
	}
	qlock(&evt_buf_lock);
	if ((evts_end+2)%EVT_BUFFER_SIZE != evts_start) {
		sqMouseEvent* evt = (sqMouseEvent*)&evts[evts_end++];
		evts_end %= EVT_BUFFER_SIZE;
		evt->type = EventTypeMouse;
		evt->timeStamp = ioMSecs();
		evt->x = mouse_position.x;
		evt->y = mouse_position.y;
		evt->buttons = ioGetButtonState();
		evt->modifiers = mousemods;
		evt->reserved1 = evt->windowIndex = 0;
	}
	qunlock(&evt_buf_lock);
}

/*
 * The keyboard proc: read /dev/kbd, whose messages are a letter and a string, each ended by a
 * NUL: k and K with the keys that are down after a press or a release, c with the character a
 * press (or its repeat) made. Characters go to the input proc as Keys.
 */
static void kbdproc(void *arg) {
	char buf[512], *s, *e, *p;
	Rune held[32], r;
	int n, nheld, shift, ctl;
	Key k;

	USED(arg);
	threadsetname("squeak kbd");
	nheld = 0;
	shift = ctl = 0;
	for (;;) {
		n = read(kbdfd, buf, sizeof(buf) - 1);
		if (n <= 0)
			break;
		buf[n] = '\0';
		e = buf + n;
		for (s = buf; s < e; s += strlen(s) + 1) {
			switch (*s) {
			case 'k':
			case 'K':
				nheld = 0;
				shift = ctl = 0;
				for (p = s + 1; *p != '\0'; ) {
					p += chartorune(&r, p);
					if (r == Kshift)
						shift = 1;
					else if (r == Kctl)
						ctl = 1;
					else if (nheld < nelem(held))
						held[nheld++] = r;
				}
				mousemods = shift ? ShiftKeyBit : 0;
				ctlheld = ctl;
				break;
			case 'c':
				if (s[1] == '\0')
					break;
				chartorune(&r, s + 1);
				if (r == Runeerror)
					break;
				k = chordKey(r, held, nheld, shift, ctl);
				send(keyc, &k);
				break;
			}
		}
	}
}

/* The input proc: block until the mouse, a resize or a key, queue it, wake the image. */
void eventThread(void* data) {
	Mouse mouse;
	Rune rune;
	Key key;
	Alt a[] = {
		{nil, &mouse, CHANRCV},
		{nil, nil, CHANRCV},
		{nil, &key, CHANNOP},
		{nil, &rune, CHANNOP},
		{nil, nil, CHANEND},
	};

	USED(data);
	a[0].c = mousectl->c;
	a[1].c = mousectl->resizec;
	if (keyc != nil) {
		a[2].c = keyc;
		a[2].op = CHANRCV;
	} else {
		a[3].c = keyboardctl->c;
		a[3].op = CHANRCV;
	}
	for (;;) {
		switch (alt(a)) {
		case 0:
			queueMouse(&mouse);
			break;
		case 1:
			resized = 1;
			break;
		case 2:
			queueKey(&key);
			break;
		case 3:
			key = consKey(rune);
			queueKey(&key);
			break;
		default:
			continue;
		}
		if (inputSemaphore)
			signalSemaphoreWithIndex(inputSemaphore);
		else
			ioWakeIdle();
	}
}

/* Without the input proc (no input semaphore yet), drain the channels here. */
static void pollEvents(void) {
	Mouse mouse;
	Rune rune;
	Key key;

	while (nbrecv(mousectl->c, &mouse))
		queueMouse(&mouse);
	if (nbrecv(mousectl->resizec, nil))
		resized = 1;
	if (keyc != nil) {
		while (nbrecv(keyc, &key))
			queueKey(&key);
	} else {
		while (nbrecv(keyboardctl->c, &rune)) {
			key = consKey(rune);
			queueKey(&key);
		}
	}
}

sqInt ioProcessEvents(void) {
#ifdef __wasm__
	p9PollAsyncReaders();
#endif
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

