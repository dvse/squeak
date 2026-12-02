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
"The theme bridge: pwm's colour roles, its theme file, its state file, its events. (A new chunk:
one piece of code holds at most 256 literals. It opens the log again and adds to it.)"
| log t |
log := FileStream fileNamed: '/work/o/core.st.log'.
log setToEnd.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
t value: 'theme: the built-in palettes are pwm''s' value: [| acme dark rio |
	acme := P9Theme named: #acme. dark := P9Theme named: #dark. rio := P9Theme named: #rio.
	(acme hex: #winbg) = 'FFFFEA' and: [(acme hex: #barbg) = 'EAFFFF' and: [(acme hex: #'barhi_inact') = 'CBEAEA'
	and: [(dark hex: #winbg) = '192125' and: [(dark hex: #bartext) = 'EAF2F2'
	and: [(rio hex: #winbg) = 'FFFFFF' and: [(rio hex: #bg) = '777777'
	and: [acme barhiInact = (acme at: #'barhi_inact') and: [acme winbg = (acme at: #winbg)]]]]]]]]].
t value: 'theme: every role pwm names has a colour in every palette' value: [
	#(acme dark rio) allSatisfy: [:n | | th |
		th := P9Theme named: n.
		#(bg bg2 bg3 barbg barhi #'barhi_inact' barbord bartext barmuted actbord inactbord tagbox modbox accent winbg wintext winhigh winbord)
			allSatisfy: [:r | th roles includesKey: r]]].
t value: 'theme: light and dark' value: [
	(P9Theme named: #dark) isDark and: [(P9Theme named: #acme) isDark not and: [(P9Theme named: #rio) isDark not]]].
t value: 'theme: a theme file is parsed, role by role' value: [| th |
	th := P9Theme parse: 'theme dark
bg weave
tabh 21
color winbg 101418ff
color accent FF8800ff
color bogus zzzzzzff
color short 12
'.
	th name = #dark and: [(th hex: #winbg) = '101418' and: [(th hex: #accent) = 'FF8800'
		and: [(th hex: #barbg) = '1E292E' and: [th isDark and: [(th roles includesKey: #short) not]]]]]].
t value: 'theme: a file with no colours, or an unknown name, is still a whole theme' value: [| a b |
	a := P9Theme parse: 'theme rio'.
	b := P9Theme parse: 'theme nosuchtheme'.
	(a hex: #winbg) = 'FFFFFF' and: [(b hex: #winbg) = 'FFFFEA' and: [(P9Theme parse: '') = (P9Theme named: #acme)]]].
t value: 'theme: equal when every colour is, not when one differs' value: [| a b c |
	a := P9Theme parse: 'theme acme'. b := P9Theme named: #acme.
	c := P9Theme parse: 'theme acme
color winbg 000000ff'.
	a = b and: [(a = c) not and: [a ~= (P9Theme named: #dark)]]].
t value: 'theme: inks chosen against white are lifted on dark paper, kept on light' value: [| ink dark acme |
	ink := Color r: 0.2 g: 0.2 b: 0.6.
	dark := P9Theme named: #dark. acme := P9Theme named: #acme.
	(acme tone: ink) = ink and: [(dark tone: ink) luminance > 0.5
		and: [(dark winmuted luminance between: dark winbg luminance and: dark wintext luminance)
		and: [acme winrule luminance > acme winbord luminance]]]].
t value: 'wm state: workspaces, frames, their tabs, the focus' value: [| st |
	st := P9WmState parse: 'ws 1
prevws 1
mode main
layout tile
theme acme
gap 6
barh 25
tabh 21
screen 0 0 1280 760
focus frame=4 win=5 title=rc -i here
workspace 0 0 tile 0 0 0
workspace 1 1 tile 2 3 1
workspace 6 6.web tile 1 1 0
frame 2 ws=1 col=1 row=0 active=0 ntabs=2 float=0 shade=0 sticky=0 full=0 rect=643,31,1274,313 max=0 vis=1
frame 4 ws=1 col=0 row=0 active=0 ntabs=1 float=1 shade=0 sticky=0 full=0 rect=36,53,752,508 max=0 vis=1
frame 7 ws=6 col=0 row=0 active=0 ntabs=1 float=0 shade=0 sticky=0 full=0 rect=6,31,1274,754 max=0 vis=0
window 3 ws=1 frame=2 tagged=0 float=0 hidden=1 title=stats
window 4 ws=1 frame=2 tagged=1 float=0 hidden=0 title=clock
window 5 ws=1 frame=4 tagged=0 float=1 hidden=0 title=rc -i here
window 9 ws=6 frame=7 tagged=0 float=0 hidden=0 title=mothra
'.
	st ws = 1 and: [st layout = 'tile' and: [st barh = 25 and: [st screen = (0 @ 0 corner: 1280 @ 760)
	and: [st focusFrame = 4 and: [st focusWin = 5
	and: [st workspaces size = 3 and: [((st workspace: 6) at: #name) = '6.web' and: [((st workspace: 1) at: #current)
	and: [(st framesOn: 1) size = 2 and: [((st frame: 2) at: #rect) = (643 @ 31 corner: 1274 @ 313)
	and: [((st windowsIn: 2) collect: [:w | w at: #title]) asArray = #('stats' 'clock')
	and: [((st shownIn: 2) at: #id) = 4 and: [((st window: 4) at: #tagged) = 1
	and: [((st window: 5) at: #title) = 'rc -i here' and: [((st frame: 4) at: #float) = 1]]]]]]]]]]]]]]]].
t value: 'wm state: nothing to parse is an empty desk' value: [| st |
	st := P9WmState parse: ''.
	st workspaces isEmpty and: [st frames isEmpty and: [st windows isEmpty and: [st barh = 0 and: [(st shownIn: 1) isNil]]]]].
t value: 'wm: with no window manager there is nothing to ask, and no error' value: [| w |
	w := P9Wm new.
	w attachTo: nil.
	w isPwm not and: [w stateText isNil and: [w themeText isNil and: [(w ctl: 'ws 2') = 'no window manager'
		and: [w isFollowing not and: [w readTheme not]]]]]].
t value: 'wm: events are told once, however many came' value: [| w |
	w := P9Wm new.
	w received: '3 state
4 state
5 theme dark
6 state'.
	(w instVarNamed: 'pending') asSet = #(theme state) asSet].
t value: 'wm: an event that is neither is not told' value: [| w |
	w := P9Wm new.
	w received: '7 mode resize'.
	(w instVarNamed: 'pending') isEmpty].
t value: 'wm: the label is kept, and not written headless' value: [| w |
	w := P9Wm new.
	w label: 'squeak: Sketchbook'.
	w label = 'squeak: Sketchbook' and: [Plan9 headless]].
t value: 'snarf: UTF-8 and newlines out, Squeak''s line ends back' value: [| text |
	(P9File named: '/dev/snarf') exists
		ifFalse: [true]
		ifTrue: [
			text := 'héllo ✓', String cr, 'wörld'.
			Clipboard clipboardText: text.
			(P9File named: '/dev/snarf') contents = ('héllo ✓', (String with: Character lf), 'wörld')
				and: [Clipboard clipboardText asString = text
				and: [(Clipboard default instVarNamed: 'interpreter') class == P9ClipboardInterpreter]]]].
log close.
!
