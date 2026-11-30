all: 
	cd Plan9
	mk clean
	mk

install: 
	cp Plan9/squeak /$objtype/bin/squeak
	cp rc/run_squeak rc/squeakfs rc/st /rc/bin
	cp man/squeak /sys/man/1/squeak
	mkdir -p /sys/lib/squeak
	dircp image /sys/lib/squeak
	cp Plan9/st/Plan9-*.st /sys/lib/squeak
	echo The command run_squeak will start Squeak! File in /sys/lib/squeak/Plan9-*.st for squeakfs and the Plan 9 apps.

uninstall:
	rm -r /sys/lib/squeak
	rm /sys/man/1/squeak
	rm /rc/bin/run_squeak /rc/bin/squeakfs /rc/bin/st
	rm /$objtype/bin/squeak

nuke:
	cd Plan9
	mk clean

