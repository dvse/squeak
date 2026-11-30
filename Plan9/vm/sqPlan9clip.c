/*
 * Squeak clipboard functions for Plan9.
 *
 * Author: Alex Franchuk (alex.franchuk@gmail.com)
 *
 * HyperPlan9 change (dvse/squeak, branch hyperplan9): the clipboard is rio's snarf buffer,
 * /dev/snarf (UTF-8), so text copied in Squeak pastes in acme and rc windows and back. The
 * image converts between UTF-8 and Squeak strings (Plan9 package, P9Clipboard).
 */

#include "sq.h"

static char *snarf;
static long nsnarf;

/* Read all of /dev/snarf; an absent or unreadable snarf buffer is empty. */
static void loadsnarf(void) {
	int fd;
	long n, cap;
	char *p;

	free(snarf);
	snarf = NULL;
	nsnarf = 0;
	if ((fd = open("/dev/snarf", OREAD)) < 0)
		return;
	cap = 8192;
	if ((snarf = malloc(cap)) == NULL) {
		close(fd);
		return;
	}
	for (;;) {
		if (nsnarf == cap) {
			cap *= 2;
			if ((p = realloc(snarf, cap)) == NULL)
				break;
			snarf = p;
		}
		n = read(fd, snarf + nsnarf, cap - nsnarf);
		if (n <= 0)
			break;
		nsnarf += n;
	}
	close(fd);
}

sqInt clipboardSize(void) {
	loadsnarf();
	return nsnarf;
}

/* byteArrayIndex is the address of the String's first byte (interp.c primitiveClipboardText). */
sqInt clipboardReadIntoAt(sqInt count, sqInt byteArrayIndex, sqInt startIndex) {
	long n = count < nsnarf ? count : nsnarf;

	if (n > 0)
		memmove(pointerForOop(byteArrayIndex) + startIndex, snarf, n);
	return n;
}

sqInt clipboardWriteFromAt(sqInt count, sqInt byteArrayIndex, sqInt startIndex) {
	int fd;
	long n;

	if ((fd = open("/dev/snarf", OWRITE|OTRUNC)) < 0)
		return 0;
	n = write(fd, pointerForOop(byteArrayIndex) + startIndex, count);
	close(fd);
	return n < 0 ? 0 : n;
}
