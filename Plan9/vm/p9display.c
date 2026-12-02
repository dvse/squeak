/*
 * Plan9 Squeak display/io functions.
 *
 * Author: Alex Franchuk (alex.franchuk@gmail.com)
 *
 * HyperPlan9 changes (dvse/squeak, branch hyperplan9): the new window's size comes from
 * $squeakwindow (newwindow(2)'s arguments, such as "-dx 1150 -dy 820"; run_squeak sets it from
 * the screen), else 800x600 as before. With -inwindow, or $squeakwindow set to "current",
 * Squeak draws in the window it was started in, as Plan 9's graphics programs do: under a
 * tiling window manager (pwm) that window already has its place, and a second one would only
 * fight for it. With no window system ($wsys unset: rio is not running) Squeak draws on the
 * whole screen and is itself the window system. With -headless (sqPlan9main.c) there is no
 * display at all. The window's label is "squeak"; the image adds what is in front
 * (P9Desk, /dev/label).
 */

#define _PLAN9_SOURCE

#include "sq.h"

#include <draw.h>
#include <cursor.h>
#include <stdio.h>

extern int sqHeadless;
extern int sqInWindow;

void resizeWindow(int width, int height) {
	int fd;

	if (sqHeadless)
		return;
	fd = open("/dev/wctl", ORDWR);
	if(fd < 0)
		return;
	fprint(fd, "resize -dx %d -dy %d", width, height);
	close(fd);
}

void positionWindow(int x, int y) {
	int fd;

	if (sqHeadless)
		return;
	fd = open("/dev/wctl", ORDWR);
	if(fd < 0)
		return;
	fprint(fd, "move -minx %d -miny %d", x, y);
	close(fd);
}

int displayInit(void) {
	char *wsys, *win;

	if (sqHeadless)
		return 0;
	wsys = getenv("wsys");
	win = getenv("squeakwindow");
	if (win != NULL && strcmp(win, "current") == 0)
		sqInWindow = 1;
	if (wsys != NULL && *wsys != '\0' && !sqInWindow) {
		if (newwindow(win != NULL && *win != '\0' ? win : "-dx 800 -dy 600") == -1) {
			printf("Could not create new window: %r\n");
			free(win);
			free(wsys);
			return -1;
		}
	}
	free(win);
	free(wsys);
	if (initdraw(0,0,"squeak") == -1) {
		printf("Could not initialize display: %r\n");
		return -1;
	}
	return 0;
}

void displayDestroy(void) {
}
