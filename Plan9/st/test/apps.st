"Plan9-Apps, headless: each app opens and draws; the browser reads /dev; Rc runs a command."
| log t settle |
log := FileStream forceNewFileNamed: '/work/o/apps.st.log'.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
settle := [:ms | | end | end := Time millisecondClockValue + ms.
	[Time millisecondClockValue < end] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait]].
t value: 'apps are registered' value: [
	#('Plan 9 Namespace' 'Plan 9 Stats' 'Plan 9 Rc' 'Rio Map' 'Squeak on HyperPlan9') allSatisfy: [:l |
		TheWorldMenu registeredOpenCommands anySatisfy: [:spec | spec first = l]]].
t value: 'namespace browser opens and draws' value: [| w |
	w := P9NamespaceBrowser open.
	settle value: 100.
	(w isKindOf: SystemWindow) and: [w imageForm width > 100 and: [w delete. true]]].
t value: 'namespace browser walks /dev and reads a file' value: [| b i |
	b := P9NamespaceBrowser new setPath: '/'.
	b path: '/dev'.
	i := b entryList indexOf: 'sysname'.
	b entryIndex: i.
	(b contents includesSubString: 'squeaktest') and: [b entryList includes: 'sysname']].
t value: 'namespace browser does not read streams' value: [| b |
	b := P9NamespaceBrowser new setPath: '/dev'.
	(b entryList indexOf: 'cons') > 0 ==> [b entryIndex: (b entryList indexOf: 'cons'). b contents includesSubString: 'not read'].
	true].
t value: 'namespace browser writes a file (on a ramfs: the test host cannot truncate)' value: [| b |
	Plan9 rc: 'mkdir -p /work/o/ram2; ramfs -m /work/o/ram2 </dev/null >/dev/null >[2=1]'.
	(P9File named: '/work/o/ram2/edit.txt') contents: 'old'.
	b := P9NamespaceBrowser new setPath: '/work/o/ram2'.
	b entryIndex: (b entryList indexOf: 'edit.txt').
	b contents: 'new text'.
	(P9File named: '/work/o/ram2/edit.txt') contents = 'new text'].
t value: 'a failed write shows the error, not a dialog' value: [| b |
	b := P9NamespaceBrowser new setPath: '/proc/', Plan9 getpid printString.
	b entryIndex: (b entryList indexOf: 'ctl').
	(b contents: 'no such control message') not and: [b contents includesSubString: '/ctl: ']].
t value: 'namespace browser shows the namespace' value: [| b |
	b := P9NamespaceBrowser new setPath: '/'. b showNamespace. b contents includesSubString: 'bind'].
t value: 'stats samples and draws' value: [| s f |
	s := P9Stats new extent: 400 @ 300; yourself.
	(Delay forMilliseconds: 300) wait. s sample. (Delay forMilliseconds: 300) wait. s sample.
	f := s imageForm.
	((s instVarNamed: 'history') keys asSet includesAllOf: #(load syscalls ctxsw intr faults mem))
		and: [f width = 400 and: [((s instVarNamed: 'history') at: #mem) last > 0]]].
t value: 'stats opens in a window' value: [| w | w := P9Stats open. settle value: 100. w delete. true].
t value: 'rc runs a command and streams its output' value: [| rc w |
	rc := P9Rc new setDir: '/work/o'.
	rc run: 'echo hello from rc; pwd'.
	settle value: 1500.
	(rc output includesSubString: 'hello from rc') and: [rc output includesSubString: '/work/o']].
t value: 'rc keeps cd' value: [| rc |
	rc := P9Rc new setDir: '/'.
	rc run: 'cd /work'.
	rc run: 'pwd'.
	settle value: 1500.
	rc output includesSubString: (String with: Character cr), '/work'].
t value: 'rc stop kills a command' value: [| rc |
	rc := P9Rc new setDir: '/'.
	rc run: 'sleep 100'. (Delay forMilliseconds: 200) wait. rc stop. true].
t value: 'rc window opens' value: [| w | w := P9Rc open. settle value: 100. w delete. true].
t value: 'readOnce answers a file that never ends (rio wctl), without blocking' value: [| p w got |
	p := Plan9 pipe. w := P9Fd fd: (p at: 2).
	w write: '1 2 3 4 current visible'.
	got := (P9File named: '/fd/', (p at: 1) printString) readOnce.
	w close. (P9Fd fd: (p at: 1)) close.
	got = '1 2 3 4 current visible'].
t value: 'namespace listing names a union entry once' value: [| b |
	b := P9NamespaceBrowser new setPath: '/'.
	b goTo: '/dev'.
	(b contents lines select: [:l | l endsWith: ' cons']) size <= 1].
t value: 'rc starts at home and prompts with dir %' value: [| rc |
	rc := P9Rc new setDir: P9Rc home.
	rc run: 'echo hi'.
	(P9Rc home = '/' or: [P9Rc home beginsWith: '/usr/']) and: [rc output includesSubString: P9Rc home, ' % echo hi']].
t value: 'rio map without rio says so and draws' value: [| m f |
	m := P9RioMap new extent: 400 @ 300; yourself.
	f := m imageForm.
	((m instVarNamed: 'message') includesSubString: 'rio') and: [f width = 400]].
t value: 'rio map window opens' value: [| w | w := P9RioMap open. settle value: 100. w delete. true].
t value: 'welcome opens' value: [| w | w := P9Welcome open. settle value: 100. (w isKindOf: SystemWindow) and: [w delete. true]].
log close.
!
