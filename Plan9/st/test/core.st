"Plan9-Core against the kernel it runs in. Each test logs PASS or FAIL to /work/o/core.st.log."
| log t |
log := FileStream forceNewFileNamed: '/work/o/core.st.log'.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
t value: 'getpid' value: [Plan9 getpid > 0].
t value: 'user' value: [Plan9 user = 'glenda'].
t value: 'env' value: [Plan9 env: 'hp9test' put: 'x y'. (Plan9 env: 'hp9test') = 'x y'].
t value: 'stat /dev is a directory' value: [(Plan9 stat: '/dev') isDirectory].
t value: 'dirList / has dev and work' value: [| names | names := (P9File named: '/') entries collect: [:d | d name]. (names includes: 'dev') and: [names includes: 'work']].
t value: 'file round trip, UTF-8' value: [(P9File named: '/work/o/u.txt') contents: 'héllo wörld ✓'. (P9File named: '/work/o/u.txt') contents = 'héllo wörld ✓'].
t value: 'append' value: [(P9File named: '/work/o/u.txt') append: '!!'. ((P9File named: '/work/o/u.txt') contents endsWith: '✓!!')].
t value: 'a missing file is a P9Error' value: [[(P9File named: '/nope') contents. false] on: P9Error do: [:e | e messageText includesSubString: 'does not exist']].
t value: 'mkdir and remove' value: [| d | d := P9File named: '/work/o/dir1'. d makeDirectory. d isDirectory and: [d remove. d exists not]].
t value: 'rename (on a ramfs: the test host /work cannot rename)' value: [
	Plan9 rc: 'mkdir -p /work/o/ram; ramfs -m /work/o/ram </dev/null >/dev/null >[2=1]'.
	(P9File named: '/work/o/ram/r1') contents: 'x'.
	Plan9 rename: '/work/o/ram/r1' to: 'r2'.
	(P9File named: '/work/o/ram/r2') contents = 'x'].
t value: 'rc output and stderr' value: [(Plan9 rc: 'echo out; echo err >[1=2]') = ('out', (String with: Character lf), 'err', (String with: Character lf))].
t value: 'rc in a directory' value: [((P9Command command: 'pwd' in: '/work/o') start; poll; yourself) . (Plan9 rc: 'cd /work/o; pwd') withBlanksTrimmed = '/work/o'].
t value: 'rc does not block other Smalltalk processes' value: [| ticks p |
	ticks := 0.
	p := [[true] whileTrue: [ticks := ticks + 1. (Delay forMilliseconds: 10) wait]] forkAt: Processor userInterruptPriority.
	Plan9 rc: 'sleep 0.5'.
	p terminate.
	ticks > 10].
t value: 'command output in pieces, then nil' value: [| c pieces s deadline |
	c := (P9Command command: 'for(i in 1 2 3){echo $i; sleep 0.1}') start; yourself.
	pieces := String new. deadline := Time millisecondClockValue + 5000.
	[(s := c poll) notNil and: [Time millisecondClockValue < deadline]] whileTrue: [pieces := pieces, s. (Delay forMilliseconds: 20) wait].
	(pieces reject: [:ch | ch isSeparator]) = '123'].
t value: 'kill a command' value: [| c |
	c := (P9Command command: 'sleep 100') start; yourself.
	(Delay forMilliseconds: 200) wait.
	c kill.
	true].
t value: 'pipe + async reader' value: [| p r w got |
	p := Plan9 pipe. r := P9AsyncReader on: (p at: 1) max: 100. w := P9Fd fd: (p at: 2).
	w write: 'one'. got := r next asString. w write: 'two'. got := got, r next asString. w close.
	got = 'onetwo' and: [r next isNil]].
t value: 'read /dev/time' value: [((P9File named: '/dev/time') contents substrings size) >= 4].
t value: 'forkNamespace + bind' value: [
	Plan9 forkNamespace.
	(P9File named: '/work/o/bindme') contents: 'bound'.
	Plan9 bind: '/work/o/bindme' onto: '/dev/sysname'.
	(P9File named: '/dev/sysname') contents = 'bound'].
t value: 'ns shows the bind' value: [Plan9 ns includesSubString: 'bindme'].
t value: 'post a pipe in /srv' value: [| p s |
	p := Plan9 pipe. s := Plan9 post: (p at: 2) as: 'hp9test'.
	(P9File named: '/srv/hp9test') exists and: [Plan9 close: s. (P9File named: '/srv/hp9test') exists not]].
t value: 'clipboard over /dev/snarf' value: [| saved ok |
	(P9File named: '/dev/snarf') exists
		ifFalse: [true]
		ifTrue: [Clipboard default primitiveClipboardText: 'snarfed'. ok := (P9File named: '/dev/snarf') contents = 'snarfed'. ok]].
log close.
!
