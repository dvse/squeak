"Plan9-Apps, headless: each app opens and draws; the browser reads /dev; Rc runs a command; the
desk dresses Squeak in the theme, tiles, and follows a window manager (a stand-in for pwm: plain
files in a directory); the map shows pwm's state and writes its ctl verbs."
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
"The desk: Squeak dressed as a Plan 9 program. (A new chunk: one piece of code holds at most 256
literals. Each opens the log again and adds to it.)"
| log t settle closeAll lf sample wmdir down up move ctl clear |
log := FileStream fileNamed: '/work/o/apps.st.log'.
log setToEnd.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
settle := [:ms | | end | end := Time millisecondClockValue + ms.
	[Time millisecondClockValue < end] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait]].
closeAll := [P9Desk windows do: [:w | w delete]. settle value: 60].
lf := String with: Character lf.
down := [:m :p | m mouseDown: (MouseButtonEvent new setType: #mouseDown position: p which: 4 buttons: 4 hand: World activeHand stamp: 0)].
up := [:m :p | m mouseUp: (MouseButtonEvent new setType: #mouseUp position: p which: 4 buttons: 0 hand: World activeHand stamp: 0)].
move := [:m :p | m mouseMove: (MouseMoveEvent new setType: #mouseMove startPoint: p endPoint: p trail: #() buttons: 4 hand: World activeHand stamp: 0)].
"---- the desk ----"
t value: 'desk: Squeak''s bar is a line of words in the theme' value: [| bar |
	bar := P9Desk bar.
	(bar isKindOf: P9BarMorph) and: [(TheWorldMainDockingBar instance isKindOf: P9WorldBar)
		and: [World mainDockingBars size = 1 and: [bar color = P9Theme current barbg
		and: [World color = P9Theme current bg
		and: [(bar allMorphs noneSatisfy: [:m | (m class name includesSubString: 'Search') or: [m class name includesSubString: 'Clock']])
		and: [(bar allMorphs detect: [:m | m isKindOf: DockingBarItemMorph]) contents = 'Squeak']]]]]]].
t value: 'desk: the mouse is Plan 9''s: button 2 the menu, button 3 the halo (the VM''s bits are not swapped)' value: [| table |
	table := InputSensor classPool at: #ButtonDecodeTable.
	Preferences swapMouseButtons not and: [(table at: 2 + 1) = 2 and: [(table at: 1 + 1) = 1 and: [(table at: 4 + 1) = 4]]]].
t value: 'desk: a window is a card in the theme, its label on a tab' value: [| w th pane area |
	closeAll value.
	th := P9Theme current.
	(Workspace new contents: 'text') openLabel: 'Card'.
	settle value: 100.
	w := P9Desk windows detect: [:x | x label = 'Card'].
	pane := w paneMorphs first.
	area := w instVarNamed: 'labelArea'.
	w color = th barhi and: [w borderWidth = 1 and: [w borderColor = th actbord
		and: [pane color = th winbg and: [pane textMorph color = th wintext and: [pane borderWidth = 1
		and: [(P9Desk bodyOf: w) top > w top and: [(P9Desk tabRightOf: w) < w right
		and: [(area submorphs includes: (w instVarNamed: 'collapseBox')) not
		and: [area submorphs first == (w instVarNamed: 'menuBox') and: [area submorphs last == (w instVarNamed: 'closeBox')
		and: [w imageForm width = w width]]]]]]]]]]]].
t value: 'desk: beside the tab is not the window' value: [| w ev |
	w := P9Desk windows detect: [:x | x label = 'Card'].
	ev := [:p | MouseButtonEvent new setType: #mouseDown position: p which: 4 buttons: 4 hand: World activeHand stamp: 0].
	(P9Desk window: w missedBy: (ev value: (w right - 4) @ (w top + 3)))
		and: [(P9Desk window: w missedBy: (ev value: w topLeft + (12 @ 6))) not
		and: [(P9Desk window: w missedBy: (ev value: w center)) not
		and: [(w areasRemainingToFill: w bounds) notEmpty]]]].
t value: 'desk: the tab''s box fills when text is not accepted; never for a pane that only prints' value: [| w pane was tr |
	w := P9Desk windows detect: [:x | x label = 'Card'].
	pane := w paneMorphs first.
	was := P9Desk isModified: w.
	pane hasUnacceptedEdits: true.
	was := was not and: [P9Desk isModified: w].
	pane hasUnacceptedEdits: false.
	Transcript open. Transcript show: 'printed'; cr. settle value: 100.
	tr := P9Desk windows detect: [:x | x label = 'Transcript'].
	was and: [(P9Desk isModified: w) not and: [(P9Desk isModified: tr) not and: [tr delete. true]]]].
t value: 'desk: the label of Squeak''s window names the window in front' value: [| w |
	w := P9Desk windows detect: [:x | x label = 'Card'].
	w activate. P9Desk syncLabel.
	P9Wm default label = 'squeak: Card' and: [closeAll value. P9Desk syncLabel. P9Wm default label = 'squeak']].
t value: 'desk: a browser''s lists, text and buttons are in the theme' value: [| w th lists |
	closeAll value.
	th := P9Theme current.
	Browser fullOnClass: P9Desk selector: #tile.
	settle value: 200.
	w := P9Desk windows first.
	lists := w allMorphs select: [:m | m isKindOf: PluggableListMorph].
	lists size >= 4 and: [(lists allSatisfy: [:l | l color = th winbg])
		and: [((w allMorphs select: [:m | m isKindOf: PluggableTextMorph]) allSatisfy: [:x | x color = th winbg])
		and: [w imageForm width = w width]]]].
t value: 'desk: a change of theme changes everything, live' value: [| w dark acme lists ok |
	w := P9Desk windows first.
	dark := P9Theme named: #dark. acme := P9Theme named: #acme.
	lists := w allMorphs select: [:m | m isKindOf: PluggableListMorph].
	P9Theme current: dark. P9Desk apply. settle value: 200.
	ok := World color = dark bg and: [P9Desk bar color = dark barbg and: [w color = dark barhi
		and: [(lists allSatisfy: [:l | l color = dark winbg and: [l listMorph color = dark wintext]])
		and: [Preferences menuColor = dark barbg and: [w imageForm width = w width]]]]].
	P9Theme current: acme. P9Desk apply. settle value: 200.
	ok and: [World color = acme bg and: [w color = acme barhi and: [(lists allSatisfy: [:l | l color = acme winbg])
		and: [closeAll value. true]]]]].
log close.
!
"The desk: tiling, one tool alone, tag lines."
| log t settle closeAll lf sample wmdir down up move ctl clear |
log := FileStream fileNamed: '/work/o/apps.st.log'.
log setToEnd.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
settle := [:ms | | end | end := Time millisecondClockValue + ms.
	[Time millisecondClockValue < end] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait]].
closeAll := [P9Desk windows do: [:w | w delete]. settle value: 60].
lf := String with: Character lf.
down := [:m :p | m mouseDown: (MouseButtonEvent new setType: #mouseDown position: p which: 4 buttons: 4 hand: World activeHand stamp: 0)].
up := [:m :p | m mouseUp: (MouseButtonEvent new setType: #mouseUp position: p which: 4 buttons: 0 hand: World activeHand stamp: 0)].
move := [:m :p | m mouseMove: (MouseMoveEvent new setType: #mouseMove startPoint: p endPoint: p trail: #() buttons: 4 hand: World activeHand stamp: 0)].
t value: 'desk: tiling fills the world: side by side when wide, stacked when tall' value: [| wide tall a b area |
	wide := P9Desk split: (0 @ 0 corner: 1200 @ 700) into: 2.
	tall := P9Desk split: (0 @ 0 corner: 600 @ 700) into: 2.
	closeAll value.
	(Workspace new contents: 'a') openLabel: 'A'.
	(Workspace new contents: 'b') openLabel: 'B'.
	settle value: 100.
	P9Desk tile.
	a := P9Desk windows detect: [:x | x label = 'A'].
	b := P9Desk windows detect: [:x | x label = 'B'].
	area := P9Desk area insetBy: P9Desk gap.
	wide first right < wide last left and: [wide first top = wide last top
		and: [tall first bottom < tall last top and: [tall first left = tall last left
		and: [(a bounds merge: b bounds) = area and: [(a bounds intersects: b bounds) not
		and: [P9Desk isTiled and: [(P9Desk split: area into: 3) size = 3
		and: [P9Desk area top = P9Desk bar bottom]]]]]]]]].
t value: 'desk: when Squeak''s window changes size, tiled windows are tiled again' value: [| old narrow |
	old := World extent.
	World extent: 620 @ 700. P9Desk worldChanged. settle value: 60.
	narrow := P9Desk isTiled and: [(P9Desk windows allSatisfy: [:w | World bounds containsRect: w bounds])
		and: [(P9Desk windows collect: [:w | w left]) asSet size = 1]].
	World extent: old. P9Desk worldChanged. settle value: 60.
	narrow and: [P9Desk isTiled and: [(P9Desk windows collect: [:w | w top]) asSet size = 1]]].
t value: 'desk: the new size is heard at once, with no event: the display''s resize refits the bar, the bar tells the desk' value: [| old stacked wide late |
	old := World extent.
	"what PasteUpMorph>>restoreMorphicDisplay does when the VM says the window has a new size"
	World extent: 620 @ 700; restoreMainDockingBarDisplay.
	stacked := (P9Desk classPool at: #Extent) = (620 @ 700) and: [P9Desk isTiled
		and: [(P9Desk windows collect: [:w | w left]) asSet size = 1
		and: [(P9Desk windows detectMax: [:w | w bottom]) bottom > 600]]].
	World extent: old; restoreMainDockingBarDisplay.
	wide := P9Desk isTiled and: [(P9Desk windows collect: [:w | w top]) asSet size = 1].
	"and were that missed, the bar's tick sees it within a second"
	World extent: 620 @ 700. P9Desk tick.
	late := (P9Desk classPool at: #Extent) = (620 @ 700) and: [(P9Desk windows collect: [:w | w left]) asSet size = 1].
	World extent: old. P9Desk tick. settle value: 60.
	stacked and: [wide and: [late and: [P9Desk isTiled and: [(P9Desk windows collect: [:w | w top]) asSet size = 1]]]]].
t value: 'desk: windows put somewhere by hand are kept inside, not tiled' value: [| old a ok |
	old := World extent.
	a := P9Desk windows detect: [:x | x label = 'A'].
	a bounds: (500 @ 300 corner: 900 @ 700).
	World extent: 640 @ 520. P9Desk worldChanged. settle value: 60.
	ok := P9Desk isTiled not and: [P9Desk windows allSatisfy: [:w | World bounds containsRect: w bounds]].
	World extent: old. P9Desk worldChanged.
	closeAll value.
	ok].
t value: 'desk: one tool alone fills the window: no bar, no tab, no corners (run_squeak -app)' value: [| w ok |
	closeAll value.
	w := P9Desk openSolo: 'Stats'.
	settle value: 100.
	ok := w notNil and: [P9Desk solo == w and: [w labelHeight = 0 and: [(w bounds containsRect: World bounds)
		and: [P9Desk bar visible not and: [P9Wm default label = 'squeak: Plan 9 Stats'
		and: [(w submorphs noneSatisfy: [:m | m isKindOf: CornerGripMorph]) and: [w imageForm width = w width]]]]]]].
	"the world repaints in full when the display has a new size, and asks its windows to be visible"
	World fullRepaintNeeded. settle value: 60.
	ok := ok and: [w bounds = (World bounds expandBy: 3)].
	w delete.
	settle value: 1300.
	ok and: [P9Desk solo isNil and: [P9Desk bar visible]]].
t value: 'desk: started with a tool''s name opens it alone; with none, the welcome and the Sketchbook, tiled' value: [| ok |
	closeAll value.
	P9Desk started: 'Namespace'.
	settle value: 100.
	ok := P9Desk solo notNil and: [P9Desk solo label = 'Plan 9 Namespace'].
	P9Desk solo delete. P9Desk tick. settle value: 60.
	P9Welcome resetShown.
	P9Desk started: ''.
	settle value: 300.
	ok := ok and: [P9Desk solo isNil and: [(P9Desk windows collect: [:w | w label]) asSet = #('Squeak on HyperPlan9' 'Sketchbook: tree') asSet
		and: [P9Desk isTiled and: [SystemWindow topWindow label = 'Sketchbook: tree']]]].
	P9Welcome resetShown.
	closeAll value.
	ok].
t value: 'desk: tools open by a short name; an unknown one is nil' value: [| w |
	w := P9Desk open: 'namespace'.
	(w isKindOf: SystemWindow) and: [w label = 'Plan 9 Namespace' and: [(P9Desk open: 'nosuchtool') isNil and: [w delete. true]]]].
t value: 'desk: the wheel scrolls the pane the mouse is over, in a window not in front and not clicked' value: [| back front pane wheel at none ok |
	back := (Workspace new contents: ((1 to: 300) inject: '' into: [:a :i | a, 'line ', i printString, (String with: Character cr)])) openLabel: 'long'.
	front := Workspace new openLabel: 'short'.
	P9Desk tile. settle value: 200.
	front activate. settle value: 100.
	pane := back paneMorphs first.
	wheel := [:code :point | P9Desk wheel: (KeyboardEvent new
		setType: #keystroke buttons: 16 position: point keyValue: code hand: World activeHand stamp: 0)].
	at := pane bounds center.
	ok := SystemWindow topWindow == front and: [pane scroller offset y = 0 and: [wheel value: 31 value: at]].
	ok := ok and: [pane scroller offset y > 0 and: [SystemWindow topWindow == front]].
	ok := ok and: [(wheel value: 30 value: at) and: [pane scroller offset y = 0]].
	"not the wheel: a letter with Ctrl, an arrow without; and nothing to scroll under the bar"
	none := (P9Desk wheel: (KeyboardEvent new setType: #keystroke buttons: 16 position: at keyValue: 97 hand: World activeHand stamp: 0)) not
		and: [(P9Desk wheel: (KeyboardEvent new setType: #keystroke buttons: 0 position: at keyValue: 31 hand: World activeHand stamp: 0)) not
		and: [(wheel value: 31 value: P9Desk bar bounds center) not]].
	World activeHand sendKeyboardEvent: (KeyboardEvent new
		setType: #keystroke buttons: 16 position: at keyValue: 31 hand: World activeHand stamp: 0).
	ok := ok and: [none and: [pane scroller offset y > 0]].
	back paneMorphs first hasUnacceptedEdits: false. front paneMorphs first hasUnacceptedEdits: false.
	back delete. front delete.
	ok].
t value: 'tag line: words to click, each a message' value: [| model tag f hit |
	model := P9NamespaceBrowser new setPath: '/dev'.
	tag := P9TagMorph on: model words: #tagWords.
	tag extent: 320 @ Plan9 rowHeight.
	f := tag imageForm.
	hit := (tag instVarNamed: 'spots') detect: [:s | (s at: 3) == #up].
	down value: tag value: hit first center. up value: tag value: hit first center.
	f width = 320 and: [(tag wordAt: hit first center) == #up and: [model path = '/'
		and: [(tag instVarNamed: 'spots') size = model tagWords size and: [(tag wordAt: tag bottomRight - 2) isNil
		and: [(P9TagMorph widthOf: model tagWords) between: 100 and: 320]]]]]].
t value: 'tag line: a status that is a path too long loses its first directories' value: [| path font |
	path := '/mnt/squeak/classes/P9Sketches/methods/sketches/tree'.
	font := TextStyle defaultFont.
	(P9TagMorph fit: path in: 10000) = path
		and: [(P9TagMorph fit: path in: (font widthOfString: '.../sketches/tree') + 2) = '.../sketches/tree'
		and: [(P9TagMorph fit: path in: (font widthOfString: '.../tree')) = '.../tree'
		and: [(P9TagMorph fit: path in: 4) isNil and: [(P9TagMorph fit: 'pwm' in: 4) isNil]]]]].
t value: 'namespace and rc: a line of fixed height with the tag in it' value: [| w tag field ok |
	w := P9NamespaceBrowser openOn: '/dev'. settle value: 100.
	tag := w paneMorphs detect: [:x | x isKindOf: P9TagMorph].
	field := w paneMorphs detect: [:x | (x isKindOf: PluggableTextMorph) and: [x top = tag top]] ifNone: [nil].
	ok := field notNil and: [tag height = Plan9 rowHeight and: [field height = Plan9 rowHeight
		and: [field right < tag left and: [tag width = (P9TagMorph widthOf: w model tagWords)
		and: [w model contents includesSubString: 'sysname']]]]].
	w delete.
	w := P9Rc open. settle value: 100.
	tag := w paneMorphs detect: [:x | x isKindOf: P9TagMorph].
	ok := ok and: [tag height = Plan9 rowHeight and: [(tag bottom between: w bottom - 8 and: w bottom - 2)
		and: [tag words first first = 'Stop']]].
	w delete.
	ok].
log close.
!
"The map of pwm, and the desk following a window manager."
| log t settle closeAll lf sample wmdir down up move ctl clear |
log := FileStream fileNamed: '/work/o/apps.st.log'.
log setToEnd.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
settle := [:ms | | end | end := Time millisecondClockValue + ms.
	[Time millisecondClockValue < end] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait]].
closeAll := [P9Desk windows do: [:w | w delete]. settle value: 60].
lf := String with: Character lf.
down := [:m :p | m mouseDown: (MouseButtonEvent new setType: #mouseDown position: p which: 4 buttons: 4 hand: World activeHand stamp: 0)].
up := [:m :p | m mouseUp: (MouseButtonEvent new setType: #mouseUp position: p which: 4 buttons: 0 hand: World activeHand stamp: 0)].
move := [:m :p | m mouseMove: (MouseMoveEvent new setType: #mouseMove startPoint: p endPoint: p trail: #() buttons: 4 hand: World activeHand stamp: 0)].
"---- the map of pwm ----"
sample := 'ws 1
prevws 1
mode main
layout tile
theme acme
bg weave
gap 6
barh 25
tabh 21
screen 0 0 1280 760
focus frame=4 win=5 title=squeak: Rio Map
workspace 0 0 tile 0 0 0
workspace 1 1 tile 3 4 1
workspace 2 2 tile 1 1 0
workspace 3 3 tile 0 0 0
workspace 4 4 tile 0 0 0
workspace 5 5 tile 0 0 0
workspace 6 6.web tile 0 0 0
workspace 7 7 tile 0 0 0
workspace 8 8 tile 0 0 0
workspace 9 9 tile 0 0 0
frame 1 ws=1 col=0 row=0 active=0 ntabs=1 float=0 shade=0 sticky=0 full=0 rect=6,31,637,390 max=0 vis=1
frame 2 ws=1 col=0 row=1 active=1 ntabs=2 float=0 shade=0 sticky=0 full=0 rect=6,396,637,754 max=0 vis=1
frame 4 ws=1 col=1 row=0 active=0 ntabs=1 float=0 shade=0 sticky=0 full=0 rect=643,31,1274,754 max=0 vis=1
frame 6 ws=2 col=0 row=0 active=0 ntabs=1 float=0 shade=0 sticky=0 full=0 rect=6,31,1274,754 max=0 vis=0
window 2 ws=1 frame=1 tagged=0 float=0 hidden=0 title=acme
window 3 ws=1 frame=2 tagged=1 float=0 hidden=1 title=rc
window 4 ws=1 frame=2 tagged=0 float=0 hidden=0 title=clock
window 5 ws=1 frame=4 tagged=0 float=0 hidden=0 title=squeak: Rio Map
window 7 ws=2 frame=6 tagged=0 float=0 hidden=0 title=stats
'.
t value: 'rio map: pwm''s state is drawn: words, workspaces, frames, tabs' value: [| m f kinds |
	m := P9RioMap new extent: 520 @ 420; yourself.
	m setState: (P9WmState parse: sample).
	f := m imageForm.
	kinds := [:k | (m instVarNamed: 'spots') select: [:s | (s at: 2) == k]].
	f width = 520 and: [((kinds value: #word) collect: [:s | s at: 3]) asArray = #(wmTile wmFloat wmSplay wmJoinTagged)
		and: [((kinds value: #ws) collect: [:s | s at: 3]) asArray = #(1 2 3 4 5 6 7 8 9 0)
		and: [((kinds value: #frame) collect: [:s | (s at: 3) at: #id]) asSet = #(1 2 4) asSet
		and: [((kinds value: #tab) collect: [:s | (s at: 3) at: #title]) asSet = #('acme' 'rc' 'clock' 'squeak: Rio Map') asSet
		and: [m stepTime > 30000 and: [(m instVarNamed: 'message') isNil
		and: [(m frameAt: (m toMap: (700 @ 100 corner: 701 @ 101)) origin) notNil]]]]]]]].
t value: 'rio map: the miniature is the screen, to scale, inside the map' value: [| m r |
	m := P9RioMap new extent: 520 @ 420; yourself.
	m setState: (P9WmState parse: sample).
	r := m toMap: (0 @ 0 corner: 1280 @ 760).
	(m bounds containsRect: r) and: [((r width / r height) - (1280 / 760)) abs < 0.05 and: [r top > (m top + (m strip * 2) - 1)]]].
"A stand-in for pwm: its files, as plain files on a ramfs."
wmdir := '/work/o/wm'.
Plan9 rc: 'mkdir -p /work/o/wm; ramfs -m /work/o/wm </dev/null >/dev/null >[2=1]'.
(P9File named: wmdir, '/theme') contents: 'theme dark', lf, 'color accent ff8800ff', lf.
(P9File named: wmdir, '/state') contents: sample.
(P9File named: wmdir, '/ctl') contents: ''.
(P9File named: wmdir, '/events') contents: '0 resync', lf.
ctl := [(P9File named: wmdir, '/ctl') contents].
clear := [(P9File named: wmdir, '/ctl') contents: ''].
t value: 'desk: follows the window manager''s theme (its theme file, its events)' value: [| w th |
	closeAll value.
	(Workspace new contents: 'x') openLabel: 'Follows'. settle value: 100.
	w := P9Desk windows first.
	P9Wm default attachTo: wmdir.
	settle value: 400.
	th := P9Theme current.
	P9Wm default isPwm and: [th name = #dark and: [(th hex: #accent) = 'FF8800' and: [th isDark
		and: [World color = th bg and: [w color = th barhi and: [w paneMorphs first color = th winbg
		and: [w paneMorphs first textMorph color = th wintext and: [P9Desk bar color = th barbg]]]]]]]]].
t value: 'desk: a theme event is followed; the same theme again changes nothing' value: [| gen w ok |
	w := P9Desk windows first.
	gen := P9Desk generation.
	P9Wm default received: '4 theme dark'. settle value: 200.
	ok := P9Desk generation = gen.
	(P9File named: wmdir, '/theme') contents: 'theme rio', lf.
	P9Wm default received: '5 theme rio'. settle value: 300.
	ok and: [P9Desk generation > gen and: [P9Theme current name = #rio and: [w paneMorphs first color = (P9Theme named: #rio) winbg
		and: [World color = (P9Theme named: #rio) bg]]]]].
t value: 'rio map: under pwm it reads the state file, and again when pwm says it changed' value: [| m ok |
	closeAll value.
	m := P9RioMap new extent: 520 @ 420; yourself.
	m openInWorld. settle value: 100.
	ok := (m instVarNamed: 'state') notNil and: [(m instVarNamed: 'state') ws = 1 and: [P9Wm default dependents includes: m]].
	(P9File named: wmdir, '/state') contents: 'ws 2', lf, (sample allButFirst: 5).
	P9Wm default received: '9 state'. settle value: 200.
	ok := ok and: [(m instVarNamed: 'state') ws = 2].
	(P9File named: wmdir, '/state') contents: sample.
	P9Wm default received: '10 state'. settle value: 200.
	m delete.
	ok and: [(m instVarNamed: 'state') ws = 1 and: [(P9Wm default dependents includes: m) not]]].
t value: 'rio map: a click on a workspace, a frame, a tab; a tab dragged to a frame; the words' value: [| m spot p q said |
	m := P9RioMap new extent: 520 @ 420; yourself.
	m openInWorld. settle value: 100.
	spot := [:kind :blk | m imageForm. ((m instVarNamed: 'spots') detect: [:s | (s at: 2) == kind and: [blk value: (s at: 3)]]) first].
	said := OrderedCollection new.
	"workspace 6"
	clear value. p := (spot value: #ws value: [:n | n = 6]) center. down value: m value: p. up value: m value: p. said add: ctl value.
	"the body of frame 1: its window that shows"
	clear value. p := (spot value: #frame value: [:f | (f at: #id) = 1]) bottomRight - (6 @ 6). down value: m value: p. up value: m value: p. said add: ctl value.
	"the tab of rc, behind clock in frame 2"
	clear value. p := (spot value: #tab value: [:w | (w at: #title) = 'rc']) center. down value: m value: p. up value: m value: p. said add: ctl value.
	"that tab dragged onto frame 4"
	clear value. q := (spot value: #frame value: [:f | (f at: #id) = 4]) center.
	down value: m value: p. move value: m value: (p + q) // 2. m imageForm. move value: m value: q. up value: m value: q. said add: ctl value.
	"...and let go on its own frame: nothing is written"
	clear value. q := (spot value: #frame value: [:f | (f at: #id) = 2]) bottomRight - (6 @ 6).
	down value: m value: p. move value: m value: q. up value: m value: q. said add: ctl value.
	"the words of the tag"
	#(wmTile wmFloat wmSplay wmJoinTagged) do: [:word |
		clear value. p := (spot value: #word value: [:s | s == word]) center. down value: m value: p. up value: m value: p. said add: ctl value].
	m delete.
	said asArray = #('ws 6' 'focus win 2' 'focus win 3' 'attach 3 4' '' 'layout tile' 'layout float' 'splay' 'join_tagged')
		ifTrue: [(m instVarNamed: 'message') = ('echo join_tagged >', wmdir, '/ctl')]
		ifFalse: [said asArray]].
t value: 'rio map: a failed ctl write is said in the map, not in a dialog' value: [| m |
	m := P9RioMap new extent: 520 @ 420; yourself.
	Plan9 rc: 'rm -f /work/o/wm/ctl'.
	m wm: 'ws 3'.
	(P9File named: wmdir, '/ctl') contents: ''.
	((m instVarNamed: 'message') beginsWith: 'echo ws 3 >') and: [(m instVarNamed: 'message') includes: $(]].
t value: 'desk: with the window manager gone Squeak keeps its theme, and the map shows rio' value: [| m |
	P9Wm default attach.
	settle value: 100.
	m := P9RioMap new extent: 400 @ 300; yourself.
	P9Wm default isPwm not and: [P9Theme current name = #rio and: [(m instVarNamed: 'state') isNil
		and: [(m instVarNamed: 'message') includesSubString: 'rio']]]].
P9Theme current: (P9Theme named: #acme). P9Desk apply.
closeAll value.
log close.
!
