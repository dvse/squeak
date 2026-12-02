"Plan9-Apps: Squeak dressed as a Plan 9 program, and small applications built on Plan 9's files
(HyperPlan9).

The desk (P9Desk) makes Squeak look and behave as a program of the Plan 9 desk it runs on. Its
colours are the window manager's (P9Theme, read from /mnt/wm/theme and followed live: P9Wm in
Plan9-Core). Windows are index cards with their label on a tab: Smalltalk-80's window, and pwm's
frame; the box on the tab is acme's (it fills when text is modified, a click has the window's
menu). Planes are flat with one-pixel rules, scroll bars are at the left, buttons are words in a
tag line (P9TagMorph), the bar of menus is a line of words (P9WorldBar, P9BarMorph). Windows
tile, and tile again when the window Squeak draws in changes size; one tool can fill it alone
(run_squeak -app Sketchbook: P9Desk openSolo:). The label of Squeak's own window says which
window is in front (/dev/label).

The applications, each in the Apps menu (and World > open...):

	Plan 9 Namespace   P9NamespaceBrowser: walk the namespace, read files, write ctl files
	Plan 9 Stats       P9Stats: stats(8) in Morphic, from /dev/sysstat and /dev/swap
	Plan 9 Rc          P9Rc: an rc shell window; output streams in while Squeak runs on
	Rio Map            P9RioMap: the desk in miniature. Under pwm: its workspaces, frames and
	                   tabs from /mnt/wm/state, redrawn when pwm says they changed; a click goes
	                   to a workspace or focuses a window, a tab dragged onto a frame is attached
	                   there, the words of its tag are pwm's ctl verbs. Under bare rio: its
	                   windows (/dev/wsys); drag one to move it, click to bring it to the front
	Squeak on HyperPlan9   P9Welcome: what is here, and squeakfs

(Sketchbook, the other entry of the menu, is the package Plan9-Sketchbook.)"!

Model subclass: #P9NamespaceBrowser
	instanceVariableNames: 'path entries index contents'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Model subclass: #P9Rc
	instanceVariableNames: 'output input dir command'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Morph subclass: #P9Stats
	instanceVariableNames: 'history last'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Morph subclass: #P9RioMap
	instanceVariableNames: 'windows screen drag dragFrom dragRect message ownId state spots dragAt over'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Object subclass: #P9Welcome
	instanceVariableNames: ''
	classVariableNames: 'Shown'
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Object subclass: #P9Desk
	instanceVariableNames: ''
	classVariableNames: 'Blank Extent Generation Solo'
	poolDictionaries: ''
	category: 'Plan9-Apps'!

TheWorldMainDockingBar subclass: #P9WorldBar
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

DockingBarMorph subclass: #P9BarMorph
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Morph subclass: #P9TagMorph
	instanceVariableNames: 'target getWords getStatus over spots pressed'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

!P9NamespaceBrowser class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	^ self openOn: '/'! !

!P9NamespaceBrowser class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
openOn: aPath
	"The window: the path and then words to click in one line at the top (acme's tag: a name,
	then commands), under it the directory at the left and the file at the right."
	| model win |
	model := self new setPath: aPath.
	win := ToolBuilder build: model.
	win
		addMorph: (P9TagMorph on: model words: #tagWords)
		fullFrame: (Plan9 topRowRight: (P9TagMorph widthOf: model tagWords)).
	^ ToolBuilder default open: win! !

!P9NamespaceBrowser class methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
streamNames
	"Files that wait for input (or never end): never read them from a browser."
	^ #('mouse' 'cons' 'kbd' 'kbin' 'kprint' 'kbdin' 'consctl' 'cursor' 'audio' 'listen' 'data' 'screen' 'window' 'note' 'notepg' 'wait' 'kmesg' 'snarf' 'text' 'wdir' 'kbdcons')! !

!P9NamespaceBrowser class methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
peek: aPath
	"Up to 64 KB of aPath as text, waiting at most half a second (a device may never answer)."
	| name fd reader bytes |
	name := (P9File named: aPath) name.
	((self streamNames includes: name)
		or: [(aPath beginsWith: '/srv/') or: [(aPath beginsWith: '/fd/') or: [aPath beginsWith: '/mnt/squeak']]])
		ifTrue: [^ '(not read: ', aPath, ' is a stream or a service)'].
	fd := [P9Fd open: aPath mode: Plan9 OREAD] on: P9Error do: [:e | ^ '(', e messageText, ')'].
	reader := P9AsyncReader on: fd fd max: 65536.
	bytes := reader nextTimeout: 500.
	reader stop.
	fd close.
	bytes == #none ifTrue: [^ '(no data within half a second)'].
	bytes ifNil: [^ ''].
	(bytes includes: 0) ifTrue: [^ '(binary: ', bytes size printString, ' bytes read)'].
	^ Plan9 toSqueakLines: (Plan9 fromUtf8: bytes)! !

!P9NamespaceBrowser methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setPath: aPath
	path := aPath.
	index := 0.
	self readEntries.
	contents := self listing: path! !

!P9NamespaceBrowser methodsFor: 'building' stamp: 'hp9 12/2/2026'!
buildWith: builder
	"(The tag's words go in beside the path: openOn:. A builder has no spec for them.)"
	| win kids |
	win := builder pluggableWindowSpec new.
	win model: self; label: 'Plan 9 Namespace'; extent: (Plan9 scaled: 760 @ 520).
	kids := OrderedCollection new.
	kids add: (builder pluggableInputFieldSpec new
		model: self; getText: #path; setText: #path:;
		frame: (Plan9 topRowLeaving: (P9TagMorph widthOf: self tagWords)); yourself).
	kids add: (builder pluggableListSpec new
		model: self; list: #entryList; getIndex: #entryIndex; setIndex: #entryIndex:;
		doubleClick: #enter; frame: (Plan9 underTopRow: 0 to: 0.38); yourself).
	kids add: (builder pluggableTextSpec new
		model: self; getText: #contents; setText: #contents:;
		frame: (Plan9 underTopRow: 0.38 to: 1); yourself).
	win children: kids.
	^ builder build: win! !

!P9NamespaceBrowser methodsFor: 'building' stamp: 'hp9 12/2/2026'!
tagWords
	"The words of the tag line, and what each sends."
	^ #(#('Up' #up) #('Refresh' #refresh) #('Namespace' #showNamespace) #('Rc' #rcHere) #('Help' #help))! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
path
	^ path! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
path: aText
	"Go to the path typed in the path field."
	| p |
	p := aText asString withBlanksTrimmed.
	(p notEmpty and: [p first = $/]) ifFalse: [p := self childPath: p].
	self goTo: p.
	^ true! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
entryList
	^ entries collect: [:d | d isDirectory ifTrue: [d name, '/'] ifFalse: [d name]]! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
entryIndex
	^ index! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
entryIndex: i
	"Select an entry: a file shows its contents, a directory its listing (double-click enters)."
	| d p |
	index := i.
	self changed: #entryIndex.
	i = 0 ifTrue: [^ self].
	d := entries at: i.
	p := self childPath: d name.
	contents := d isDirectory
		ifTrue: [self listing: p]
		ifFalse: [d lsLine, String cr, String cr, (self class peek: p)].
	self changed: #contents! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
contents
	^ contents! !

!P9NamespaceBrowser methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
contents: aText
	"Accept (Ctrl-S) writes the text to the selected file: as one message to a device or ctl
	file (length 0), else as its new contents."
	| d p text |
	index = 0 ifTrue: [^ false].
	d := entries at: index.
	d isDirectory ifTrue: [^ false].
	p := self childPath: d name.
	text := Plan9 toPlan9Lines: aText asString.
	(text beginsWith: d lsLine) ifTrue: [text := (text allButFirst: d lsLine size) withBlanksTrimmed].
	[d length = 0
		ifTrue: [(P9File named: p) ctl: text]
		ifFalse: [(P9File named: p) contents: text]]
		on: P9Error
		do: [:e |
			"not a modal dialog: the error goes in the text pane"
			contents := p, ': ', e messageText, String cr, String cr, aText asString.
			self changed: #contents.
			^ false].
	self refresh.
	^ true! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
enter
	| d |
	index = 0 ifTrue: [^ self].
	d := entries at: index.
	d isDirectory ifTrue: [self goTo: (self childPath: d name)]! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
up
	self goTo: (P9File named: path) parent path! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
refresh
	| i |
	i := index.
	self readEntries.
	self changed: #entryList.
	(i between: 1 and: entries size) ifTrue: [self entryIndex: i]! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
showNamespace
	index := 0.
	contents := 'The namespace of this Squeak (ns):', String cr, String cr, (Plan9 toSqueakLines: Plan9 ns).
	self changed: #entryIndex; changed: #contents! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
rcHere
	P9Rc openIn: path! !

!P9NamespaceBrowser methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
help
	index := 0.
	contents := 'Plan 9 Namespace

Everything in Plan 9 is a file in a namespace: devices (/dev), the network (/net), processes
(/proc), services (/srv), the window manager (/mnt/wm), and this Squeak too (squeakfs:
/mnt/squeak). Click an entry to read it, double-click a directory to enter it, type a path
above and press return to go there. Up, Refresh, Namespace (what is bound where) and Rc (a shell
in this directory) are words to click, as in acme.

Edit the text and accept (Ctrl-S) to write it back. A file of length 0 is a device or ctl file:
the text is sent as one message, as echo would. Try /dev/label (this window''s title in rio),
/mnt/wm/ctl (theme dark), or /env.

Files that would wait for input forever (mouse, cons, /srv...) are not read.'.
	contents := Plan9 toSqueakLines: contents.
	self changed: #entryIndex; changed: #contents! !

!P9NamespaceBrowser methodsFor: 'private' stamp: 'hp9 12/1/2026'!
goTo: aPath
	path := aPath.
	index := 0.
	self readEntries.
	contents := self listing: path.
	self changed: #path; changed: #entryList; changed: #entryIndex; changed: #contents! !

!P9NamespaceBrowser methodsFor: 'private' stamp: 'hp9 12/1/2026'!
readEntries
	"The directory's entries, directories first (a union lists a name once)."
	| seen |
	seen := Set new.
	entries := [(Plan9 dirList: path) asArray select: [:d |
			(seen includes: d name) ifTrue: [false] ifFalse: [seen add: d name. true]]]
		on: P9Error do: [:e | #()].
	entries := (entries select: [:d | d isDirectory]), (entries reject: [:d | d isDirectory])! !

!P9NamespaceBrowser methodsFor: 'private' stamp: 'hp9 12/1/2026'!
listing: aPath
	^ [String streamContents: [:s | | seen |
		s nextPutAll: aPath; cr; cr.
		seen := Set new.
		(Plan9 dirList: aPath) do: [:d | (seen includes: d name) ifFalse: [seen add: d name. s nextPutAll: d lsLine; cr]]]]
		on: P9Error do: [:e | aPath, ': ', e messageText]! !

!P9NamespaceBrowser methodsFor: 'private' stamp: 'hp9 12/1/2026'!
childPath: aName
	^ path = '/' ifTrue: ['/', aName] ifFalse: [path, '/', aName]! !

!P9Rc class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	^ self openIn: self home! !

!P9Rc class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
home
	| h |
	h := Plan9 env: 'home'.
	(h isNil or: [h isEmpty]) ifTrue: [h := '/usr/', Plan9 user].
	^ ((P9File named: h) isDirectory) ifTrue: [h] ifFalse: ['/']! !

!P9Rc class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
openIn: aPath
	"The window: what the commands said, and under it a line to type the next one in, with
	the word Stop at its end."
	| model win |
	model := self new setDir: aPath.
	win := ToolBuilder build: model.
	win
		addMorph: (P9TagMorph on: model words: #tagWords)
		fullFrame: (Plan9 bottomRowRight: (P9TagMorph widthOf: model tagWords)).
	^ ToolBuilder default open: win! !

!P9Rc methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
setDir: aPath
	dir := aPath.
	input := ''.
	output := 'rc in Squeak. Type a command in the line below and press return; Stop kills it.', String cr, String cr! !

!P9Rc methodsFor: 'building' stamp: 'hp9 12/2/2026'!
buildWith: builder
	"(The word Stop goes in beside the input line: openIn:.)"
	| win kids |
	win := builder pluggableWindowSpec new.
	win model: self; label: 'Plan 9 Rc'; extent: (Plan9 scaled: 640 @ 420).
	kids := OrderedCollection new.
	kids add: (builder pluggableTextSpec new
		model: self; getText: #output; setText: nil; selection: #outputSelection;
		frame: (Plan9 overBottomRow: 0 to: 1); yourself).
	kids add: (builder pluggableInputFieldSpec new
		model: self; getText: #input; setText: #run:;
		frame: (Plan9 bottomRowLeaving: (P9TagMorph widthOf: self tagWords)); yourself).
	win children: kids.
	^ builder build: win! !

!P9Rc methodsFor: 'building' stamp: 'hp9 12/2/2026'!
tagWords
	^ #(#('Stop' #stop))! !

!P9Rc methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
output
	^ output! !

!P9Rc methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
outputSelection
	"The end of the output, so the pane follows it."
	^ output size + 1 to: output size! !

!P9Rc methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
input
	^ input! !

!P9Rc methodsFor: 'running' stamp: 'hp9 12/1/2026'!
run: aText
	"Run a command line: cd is kept here, everything else runs in rc (in dir)."
	| line |
	line := aText asString withBlanksTrimmed.
	input := ''.
	self changed: #input.
	line isEmpty ifTrue: [^ true].
	self append: dir, ' % ', line, String cr.
	(line = 'cd' or: [line beginsWith: 'cd ']) ifTrue: [self cd: (line allButFirst: 2) withBlanksTrimmed. ^ true].
	line = 'clear' ifTrue: [output := ''. self changed: #output. ^ true].
	self stop.
	command := P9Command command: line in: dir.
	command start.
	[| c | c := command. c do: [:text | WorldState addDeferredUIMessage: [self append: (Plan9 toSqueakLines: text)]]]
		forkAt: Processor userBackgroundPriority.
	^ true! !

!P9Rc methodsFor: 'running' stamp: 'hp9 12/1/2026'!
cd: arg
	| target |
	target := arg isEmpty ifTrue: [self class home] ifFalse: [arg].
	target := (Plan9 rc: 'cd ', dir, ' && cd ', target, ' && pwd') withBlanksTrimmed.
	(target notEmpty and: [target first = $/])
		ifTrue: [dir := target]
		ifFalse: [self append: target, String cr]! !

!P9Rc methodsFor: 'running' stamp: 'hp9 12/1/2026'!
stop
	command ifNotNil: [command kill. command := nil]! !

!P9Rc methodsFor: 'running' stamp: 'hp9 12/1/2026'!
append: aString
	output := output, aString.
	output size > 200000 ifTrue: [output := output last: 100000].
	self changed: #output; changed: #outputSelection! !

!P9Rc methodsFor: 'running' stamp: 'hp9 12/1/2026'!
windowIsClosing
	self stop! !

!P9Stats class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
open
	^ (self new extent: (Plan9 scaled: 460 @ 330); yourself) openInWindowLabeled: 'Plan 9 Stats'! !

!P9Stats class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
meters
	"label, sample key, unit, ink (toned to the theme's paper when drawn), fixed maximum (nil:
	scale to the history)"
	^ {
		{'load'. #load. '%'. Color r: 0.2 g: 0.45 b: 0.75. 100}.
		{'syscalls'. #syscalls. '/s'. Color r: 0.2 g: 0.6 b: 0.3. nil}.
		{'context'. #ctxsw. '/s'. Color r: 0.7 g: 0.5 b: 0.1. nil}.
		{'interrupts'. #intr. '/s'. Color r: 0.7 g: 0.25 b: 0.25. nil}.
		{'faults'. #faults. '/s'. Color r: 0.45 g: 0.3 b: 0.7. nil}.
		{'memory'. #mem. '%'. Color r: 0.15 g: 0.55 b: 0.55. 100}}! !

!P9Stats methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
initialize
	super initialize.
	self color: P9Theme current winbg.
	history := Dictionary new.
	self sample! !

!P9Stats methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
themeChanged
	"P9Desk: the theme has changed."
	self color: P9Theme current winbg.
	self changed! !

!P9Stats methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
wantsSteps
	^ true! !

!P9Stats methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
stepTime
	^ 1000! !

!P9Stats methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
step
	self sample.
	self changed! !

!P9Stats methodsFor: 'sampling' stamp: 'hp9 12/1/2026'!
sample
	"One sample of /dev/sysstat (summed over processors) and /dev/swap."
	| now totals mem secs |
	now := Time millisecondClockValue.
	totals := Array new: 10 withAll: 0.
	[(P9File named: '/dev/sysstat') lines do: [:l | | f |
		f := l substrings collect: [:x | x asNumber ifNil: [0]].
		1 to: (f size min: 10) do: [:i | totals at: i put: (totals at: i) + (f at: i)]]]
		on: P9Error do: [:e | ^ self].
	"/dev/swap: 'used/total user' counts the pages of user memory"
	mem := [| l | l := ((P9File named: '/dev/swap') lines
			detect: [:x | (x endsWith: ' user') and: [x includes: $/]] ifNone: ['0/1 user']) substrings first.
		100 * (l copyUpTo: $/) asNumber / ((l copyAfter: $/) asNumber max: 1)]
		on: Error do: [:e | 0].
	last ifNotNil: [
		secs := (now - (last at: 1)) / 1000.0 max: 0.001.
		self add: #ctxsw value: ((totals at: 2) - ((last at: 2) at: 2)) / secs.
		self add: #intr value: ((totals at: 3) - ((last at: 2) at: 3)) / secs.
		self add: #syscalls value: ((totals at: 4) - ((last at: 2) at: 4)) / secs.
		self add: #faults value: ((totals at: 5) - ((last at: 2) at: 5)) / secs.
		self add: #load value: ((totals at: 8) / 10.0 min: 100).
		self add: #mem value: mem].
	last := {now. totals}! !

!P9Stats methodsFor: 'sampling' stamp: 'hp9 12/1/2026'!
add: key value: v
	| h |
	h := history at: key ifAbsentPut: [OrderedCollection new].
	h addLast: v.
	h size > 400 ifTrue: [h removeFirst]! !

!P9Stats methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"stats(8) on the theme's paper: a row for each meter, its name and its value now at the
	left, its history drawn from the right in the meter's ink (the area in a wash of it, the
	edge in the ink), and a hairline between rows."
	| t meters rowH font y |
	t := P9Theme current.
	aCanvas fillRectangle: self bounds color: t winbg.
	meters := self class meters.
	rowH := self height // meters size.
	font := TextStyle defaultFont.
	y := self top.
	meters do: [:m | | r h max ink wash name value |
		r := self left @ y corner: self right @ (y + rowH - 1).
		ink := t tone: (m at: 4).
		wash := ink mixed: 0.3 with: t winbg.
		h := history at: (m at: 2) ifAbsent: [#()].
		max := (m at: 5) ifNil: [(h inject: 1 into: [:a :b | a max: b]) * 1.15].
		h size > 1 ifTrue: [| n x |
			n := h size min: r width // 2.
			x := r right - (n * 2).
			(h last: n) do: [:v | | top |
				top := r bottom - ((v / max) * (r height - 4)) rounded.
				top < r bottom ifTrue: [
					aCanvas fillRectangle: (x @ top corner: (x + 2) @ r bottom) color: wash.
					aCanvas fillRectangle: (x @ top extent: 2 @ 1) color: ink].
				x := x + 2]].
		name := m at: 1.
		value := h isEmpty ifTrue: ['...'] ifFalse: [h last rounded printString, (m at: 3)].
		aCanvas drawString: name at: (r left + 6) @ (r top + 3) font: font color: t winmuted.
		aCanvas drawString: value at: (r left + 12 + (font widthOfString: name)) @ (r top + 3) font: font color: t wintext.
		aCanvas fillRectangle: (r left @ r bottom extent: r width @ 1) color: t winrule.
		y := y + rowH].
	P9Desk framePane: self on: aCanvas! !

!P9RioMap class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
open
	"The map is its window's one pane: its words (Tile, Float, ...) are in its own tag line."
	| win |
	win := SystemWindow labelled: 'Rio Map'.
	win addMorph: self new frame: (0 @ 0 corner: 1 @ 1).
	win extent: (Plan9 scaled: 620 @ 440).
	^ win openInWorld! !

!P9RioMap methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
initialize
	super initialize.
	self color: P9Theme current winbg.
	windows := #().
	ownId := [(P9File named: '/dev/winid') contents withBlanksTrimmed] on: Error do: [:e | nil].
	self refresh! !

!P9RioMap methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
intoWorld: aWorld
	"Hear of pwm's events while the map shows."
	super intoWorld: aWorld.
	(P9Wm default dependents includes: self) ifFalse: [P9Wm default addDependent: self].
	self refresh! !

!P9RioMap methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
outOfWorld: aWorld
	P9Wm default removeDependent: self.
	super outOfWorld: aWorld! !

!P9RioMap methodsFor: 'updating' stamp: 'hp9 12/2/2026'!
update: aspect
	"P9Wm: pwm has said its state changed (a window opened, moved, took the focus...), or
	its theme. Nothing here polls pwm: the map is drawn again when pwm speaks."
	aspect == #state ifTrue: [drag ifNil: [self refresh]].
	aspect == #theme ifTrue: [self changed]! !

!P9RioMap methodsFor: 'updating' stamp: 'hp9 12/2/2026'!
themeChanged
	self changed! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
wantsSteps
	^ true! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
stepTime
	"Bare rio tells nobody when a window moves: look once a second. pwm does (update:)."
	^ state ifNil: [1000] ifNotNil: [60000]! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
step
	(state isNil and: [drag isNil]) ifTrue: [self refresh]! !

!P9RioMap methodsFor: 'reading' stamp: 'hp9 12/2/2026'!
refresh
	"Under pwm: its state, parsed (workspaces, frames, their tabs). Without it: rio's
	windows."
	| text |
	text := P9Wm default stateText.
	text ifNil: [state := nil. ^ self refreshRio].
	state := P9WmState parse: text.
	(message notNil and: [message beginsWith: 'Rio Map needs']) ifTrue: [message := nil].
	self changed! !

!P9RioMap methodsFor: 'reading' stamp: 'hp9 12/2/2026'!
setState: aP9WmState
	"Show this state of pwm (the tests: a state with no pwm behind it)."
	state := aP9WmState.
	message := nil.
	self changed! !

!P9RioMap methodsFor: 'reading' stamp: 'hp9 12/2/2026'!
refreshRio
	"rio's windows: /dev/wsys/n/wctl reads minx miny maxx maxy current|notcurrent visible|hidden.
	Read it once per open: rio answers the first read and blocks the next until the window changes."
	(P9File named: '/dev/wsys') isDirectory ifFalse: [
		message := 'Rio Map needs rio: run_squeak in a rio window.'.
		windows := #().
		^ self changed].
	(message notNil and: [message beginsWith: 'Rio Map needs']) ifTrue: [message := nil].
	windows := ((Plan9 dirList: '/dev/wsys') asArray collect: [:d |
		[| f label |
		 f := (P9File named: '/dev/wsys/', d name, '/wctl') readOnce substrings.
		 label := [(P9File named: '/dev/wsys/', d name, '/label') contents] on: P9Error do: [:e | ''].
		 {d name. ((f at: 1) asNumber @ (f at: 2) asNumber corner: (f at: 3) asNumber @ (f at: 4) asNumber).
		  label. (f at: 5) = 'current'. (f at: 6) = 'hidden'}]
			on: Error do: [:e | nil]]) select: [:w | w notNil].
	screen := [| h | h := ((P9File named: '/dev/screen') peekHeader) substrings.
		(h at: 2) asNumber @ (h at: 3) asNumber corner: (h at: 4) asNumber @ (h at: 5) asNumber]
		on: Error do: [:e |
			windows isEmpty
				ifTrue: [0 @ 0 corner: 1024 @ 768]
				ifFalse: [windows inject: (windows first at: 2) into: [:r :w | r merge: (w at: 2)]]].
	self changed! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/2/2026'!
strip
	"The height of a line of the map's own: its tag, the workspaces, the hint."
	^ TextStyle defaultFont height + 7! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/2/2026'!
mapArea
	"Where the miniature is: under the tag (and the workspaces), above the hint."
	| top |
	top := self top + (self strip * (state ifNil: [1] ifNotNil: [2])).
	^ (self left @ top corner: self right @ (self bottom - self strip)) insetBy: 8! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/2/2026'!
desk
	"The screen the miniature shows."
	^ state
		ifNil: [screen ifNil: [0 @ 0 corner: 1024 @ 768]]
		ifNotNil: [state screen]! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/2/2026'!
scale
	| a d |
	a := self mapArea.
	d := self desk.
	^ ((a width / (d width max: 1)) min: (a height / (d height max: 1))) max: 1 / 100! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/2/2026'!
toMap: aRectangle
	"A rectangle of the screen, in the miniature (at the top of its area, in the middle)."
	| s d a o |
	s := self scale.
	d := self desk.
	a := self mapArea.
	o := (a left + ((a width - (d width * s)) / 2 max: 0)) @ a top.
	^ (o + ((aRectangle topLeft - d topLeft) * s)) rounded
		corner: (o + ((aRectangle bottomRight - d topLeft) * s)) rounded! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
words
	"The map's tag: words to click, each a message to self. Under pwm they are its ctl
	verbs."
	^ state
		ifNil: [#(#('Tile' #tile) #('Cascade' #cascade) #('Refresh' #refresh))]
		ifNotNil: [#(#('Tile' #wmTile) #('Float' #wmFloat) #('Splay' #wmSplay) #('Join Tagged' #wmJoinTagged))]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"A drafting of the desk in the theme's colours: the tag line of words, pwm's workspaces,
	the screen in miniature (frames as cards with their tabs, as pwm draws them), a line that
	says what was last asked of the window manager. Every part that can be clicked is noted
	in spots as it is drawn."
	| t |
	t := P9Theme current.
	spots := OrderedCollection new.
	aCanvas fillRectangle: self bounds color: t winbg.
	self drawWordsOn: aCanvas.
	state
		ifNil: [self drawRioOn: aCanvas]
		ifNotNil: [
			self drawWorkspacesOn: aCanvas.
			self drawFramesOn: aCanvas].
	self drawHintOn: aCanvas.
	P9Desk framePane: self on: aCanvas! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawWordsOn: aCanvas
	"The map's tag: its words, and at the right what it is a map of."
	| t font r x status |
	t := P9Theme current.
	font := TextStyle defaultFont.
	r := self topLeft extent: self width @ self strip.
	x := P9TagMorph draw: self words in: r on: aCanvas lit: over spots: spots.
	aCanvas fillRectangle: (r left @ (r bottom - 1) extent: r width @ 1) color: t barbord.
	status := state
		ifNil: ['rio']
		ifNotNil: ['pwm   workspace ', state ws printString, '   ', (state layout ifNil: [''])].
	(r right - 8 - (font widthOfString: status)) > (x + 8) ifTrue: [
		aCanvas
			drawString: status
			at: (r right - 8 - (font widthOfString: status)) @ (r top + (r height - font height // 2))
			font: font
			color: t barmuted]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawWorkspacesOn: aCanvas
	"pwm's workspaces, 1 to 9 then 0: the one that shows is a lit slab; one with windows has
	its name in the bar's text and a mark under it; an empty one is muted."
	| t font r x order |
	t := P9Theme current.
	font := TextStyle defaultFont.
	r := self left @ (self top + self strip) extent: self width @ self strip.
	aCanvas fillRectangle: r color: t barbg.
	aCanvas fillRectangle: (r left @ (r bottom - 1) extent: r width @ 1) color: t barbord.
	order := (state workspaces select: [:w | (w at: #n) > 0]), (state workspaces select: [:w | (w at: #n) = 0]).
	x := r left + 4.
	order do: [:w | | name cell here busy |
		name := w at: #name.
		cell := x @ r top extent: (((font widthOfString: name) + 14) max: r height) @ (r height - 1).
		cell right <= r right ifTrue: [
			here := (w at: #n) = state ws.
			busy := (w at: #nwins) > 0.
			here
				ifTrue: [aCanvas fillRectangle: cell color: t barhi]
				ifFalse: [over = (w at: #n) ifTrue: [aCanvas fillRectangle: cell color: t barhiInact]].
			aCanvas
				drawString: name
				at: (cell left + (cell width - (font widthOfString: name) // 2)) @ (r top + (r height - font height // 2))
				font: font
				color: ((here or: [busy]) ifTrue: [t bartext] ifFalse: [t barmuted]).
			(busy and: [here not]) ifTrue: [
				aCanvas fillRectangle: ((cell left + 4) @ (cell bottom - 3) extent: (cell width - 8) @ 2) color: t accent].
			spots add: {cell. #ws. w at: #n}].
		x := cell right]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawFramesOn: aCanvas
	"The workspace that shows: the desk, pwm's bar across its top, the frames (those that
	float last, over the tiled ones), and the tab that is being dragged."
	| t font d frames bar |
	t := P9Theme current.
	font := TextStyle defaultFont.
	d := self toMap: self desk.
	aCanvas fillRectangle: d color: t bg.
	bar := self toMap: (self desk withBottom: self desk top + state barh).
	bar height > 1 ifTrue: [
		aCanvas fillRectangle: bar color: t barbg.
		aCanvas fillRectangle: (bar left @ (bar bottom - 1) extent: bar width @ 1) color: t barbord].
	frames := (state framesOn: state ws) select: [:f | (f at: #vis ifAbsent: [1]) ~= 0].
	frames := (frames select: [:f | (f at: #float ifAbsent: [0]) = 0]), (frames select: [:f | (f at: #float ifAbsent: [0]) ~= 0]).
	frames do: [:f | self drawFrame: f on: aCanvas].
	(drag notNil and: [(dragAt dist: dragFrom) >= 4]) ifTrue: [| title target r |
		target := self frameAt: dragAt.
		(target notNil and: [(target at: #id) ~= (drag at: #frame ifAbsent: [0])]) ifTrue: [
			aCanvas frameRectangle: (self toMap: (target at: #rect)) width: 2 color: t accent].
		title := self titleOf: drag.
		r := dragAt + (8 @ 4) extent: ((font widthOfString: title) + 12) @ (font height + 4).
		aCanvas frameAndFillRectangle: r fillColor: t barhi borderWidth: 1 borderColor: t accent.
		aCanvas drawString: title at: r topLeft + (6 @ 2) font: font color: t bartext]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawFrame: f on: aCanvas
	"A frame as pwm draws it: a slab with a hairline outline (lit, for the frame in front),
	paper inside its ring, its windows as tabs on its shoulder. The tab that shows is part of
	the slab; a tagged window has acme's box before its name; this Squeak is underlined. A
	frame that is shaded is its tabs alone. (Frames that float are drawn last, over the rest.)"
	| t font r id front slab line tabs tabH body x |
	t := P9Theme current.
	font := TextStyle defaultFont.
	r := self toMap: (f at: #rect).
	(r width < 10 or: [r height < 10]) ifTrue: [^ self].
	id := f at: #id.
	front := id = state focusFrame.
	slab := front ifTrue: [t barhi] ifFalse: [t barhiInact].
	line := front ifTrue: [t actbord] ifFalse: [t inactbord].
	tabs := state windowsIn: id.
	tabH := (font height + 4) min: r height // 2.
	body := r withTop: r top + tabH.
	(f at: #shade ifAbsent: [0]) ~= 0 ifTrue: [body := body withBottom: (body top + 4 min: r bottom)].
	aCanvas frameAndFillRectangle: body fillColor: slab borderWidth: 1 borderColor: line.
	body height > 9 ifTrue: [aCanvas fillRectangle: (body insetBy: 3) color: t winbg].
	spots add: {r. #frame. f}.
	x := r left.
	tabs do: [:w | | title tagged own shown cw chip tx |
		title := self titleOf: w.
		tagged := (w at: #tagged ifAbsent: [0]) ~= 0.
		own := (w at: #id) printString = ownId.
		shown := (w at: #hidden ifAbsent: [0]) = 0.
		cw := ((font widthOfString: title) + 13 + (tagged ifTrue: [10] ifFalse: [0])) min: (r width // tabs size max: 12).
		chip := x @ r top corner: ((x + cw) min: r right) @ (body top + 1).
		aCanvas fillRectangle: chip color: (shown ifTrue: [slab] ifFalse: [t barbg]).
		aCanvas fillRectangle: (chip topLeft extent: chip width @ 1) color: line.
		aCanvas fillRectangle: (chip topLeft extent: 1 @ chip height) color: line.
		aCanvas fillRectangle: ((chip right - 1) @ chip top extent: 1 @ chip height) color: line.
		shown ifFalse: [aCanvas fillRectangle: (chip left @ (chip bottom - 1) extent: chip width @ 1) color: line].
		tx := chip left + 6.
		tagged ifTrue: [
			aCanvas
				frameAndFillRectangle: (tx @ (chip top + (tabH - 7 // 2) + 1) extent: 7 @ 7)
				fillColor: t modbox borderWidth: 2 borderColor: t tagbox.
			tx := tx + 10].
		aCanvas clipBy: (chip insetBy: (1 @ 1 corner: 4 @ 0)) during: [:c |
			c drawString: title at: tx @ (chip top + 2) font: font color: (shown ifTrue: [t bartext] ifFalse: [t barmuted]).
			own ifTrue: [
				c fillRectangle: (tx @ (chip top + 3 + font ascent) extent: (font widthOfString: title) @ 1) color: t bartext]].
		spots add: {chip. #tab. w}.
		x := chip right - 1]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawRioOn: aCanvas
	"Without pwm: rio's windows, each a card (the current one lit); hidden ones are named
	under the miniature."
	| t font order |
	t := P9Theme current.
	font := TextStyle defaultFont.
	message ifNotNil: [(message beginsWith: 'Rio Map needs') ifTrue: [^ self]].
	aCanvas fillRectangle: (self toMap: self desk) color: t bg.
	order := (windows reject: [:w | w at: 4]), (windows select: [:w | w at: 4]).
	order do: [:w | | r |
		(w at: 5) ifFalse: [
			r := (drag notNil and: [(drag at: 1) = (w at: 1)]) ifTrue: [self toMap: dragRect] ifFalse: [self toMap: (w at: 2)].
			aCanvas
				frameAndFillRectangle: r
				fillColor: ((w at: 4) ifTrue: [t barhi] ifFalse: [t barhiInact])
				borderWidth: 1
				borderColor: ((w at: 4) ifTrue: [t actbord] ifFalse: [t inactbord]).
			r height > 12 ifTrue: [aCanvas fillRectangle: (r insetBy: 4) color: t winbg].
			aCanvas clipBy: (r insetBy: 5) during: [:c |
				c drawString: (self labelOf: w) at: r topLeft + (8 @ 6) font: font color: t wintext]]].
	(windows select: [:w | w at: 5]) ifNotEmpty: [:hidden |
		aCanvas drawString: 'hidden: ', ((hidden collect: [:w | self labelOf: w]) inject: '' into: [:a :b | a isEmpty ifTrue: [b] ifFalse: [a, ', ', b]])
			at: (self left + 8) @ (self bottom - (self strip * 2) + 3) font: font color: t winmuted]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawHintOn: aCanvas
	"The last line: what was last written to the window manager, or what the mouse does."
	| t text r |
	t := P9Theme current.
	text := message ifNil: [
		state
			ifNil: ['click a window to bring it to the front, drag it to move it']
			ifNotNil: ['click a tab to focus its window; drag it onto another frame to attach it there']].
	r := self left @ (self bottom - self strip) corner: self bottomRight.
	aCanvas fillRectangle: (r left @ r top extent: r width @ 1) color: t winrule.
	aCanvas clipBy: (r insetBy: (8 @ 1 corner: 8 @ 0)) during: [:c |
		c drawString: text at: (r left + 8) @ (r top + 4) font: TextStyle defaultFont color: t winmuted]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
titleOf: w
	"A pwm window's title."
	| l |
	l := (w at: #title ifAbsent: ['']) withBlanksTrimmed.
	^ l isEmpty ifTrue: ['window ', (w at: #id) printString] ifFalse: [l]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
labelOf: w
	"A rio window's label."
	| l |
	l := (w at: 3) withBlanksTrimmed.
	l isEmpty ifTrue: [l := 'window ', (w at: 1)].
	(w at: 1) = ownId ifTrue: [l := l, ' (this Squeak)'].
	^ l! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handlesMouseDown: evt
	^ true! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handlesMouseOver: evt
	^ true! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handleMouseMove: anEvent
	"(Also with no button down: the word or the workspace under the mouse lights.)"
	(anEvent anyButtonPressed or: [anEvent hand hasSubmorphs]) ifFalse: [self hover: anEvent position].
	^ super handleMouseMove: anEvent! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
hover: aPoint
	| spot now |
	spot := self spotAt: aPoint.
	now := (spot notNil and: [#(#word #ws) includes: (spot at: 2)]) ifTrue: [spot at: 3].
	now = over ifFalse: [
		over := now.
		self changed]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseLeave: evt
	over ifNotNil: [
		over := nil.
		self changed]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
spotAt: aPoint
	"What was drawn under aPoint that can be clicked: {rectangle. kind. what}, the last
	drawn first (a tab before its frame). nil for nothing."
	spots ifNil: [^ nil].
	^ spots reversed detect: [:s | s first containsPoint: aPoint] ifNone: [nil]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
frameAt: aPoint
	"The pwm frame drawn under aPoint, or nil."
	spots ifNil: [^ nil].
	^ (spots reversed detect: [:s | (s at: 2) == #frame and: [s first containsPoint: aPoint]] ifNone: [^ nil]) at: 3! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
windowAt: aPoint
	"The topmost (current last) visible rio window under aPoint."
	| order |
	order := (windows reject: [:w | w at: 4]), (windows select: [:w | w at: 4]).
	^ order reverse detect: [:w | (w at: 5) not and: [(self toMap: (w at: 2)) containsPoint: aPoint]] ifNone: [nil]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseDown: evt
	"A word of the tag does what it says. Under pwm a workspace is gone to (ws N), a frame's
	window takes the focus (focus win W), and a tab starts a drag (or, with button 2, has a
	menu). Under bare rio a window starts a drag."
	| spot kind w |
	spot := self spotAt: evt position.
	(spot notNil and: [(spot at: 2) == #word]) ifTrue: [^ self perform: (spot at: 3)].
	state ifNil: [
		w := self windowAt: evt position.
		w ifNil: [^ self].
		evt yellowButtonPressed ifTrue: [^ self menuFor: w].
		drag := w.
		dragFrom := evt position.
		^ dragRect := w at: 2].
	spot ifNil: [^ self].
	kind := spot at: 2.
	kind == #ws ifTrue: [^ self wm: 'ws ', (spot at: 3) printString].
	kind == #tab ifTrue: [
		evt yellowButtonPressed ifTrue: [^ self tabMenu: (spot at: 3)].
		drag := spot at: 3.
		^ dragFrom := dragAt := evt position].
	kind == #frame ifTrue: [
		w := state shownIn: ((spot at: 3) at: #id).
		^ w
			ifNil: [self wm: 'focus frame ', ((spot at: 3) at: #id) printString]
			ifNotNil: [self wm: 'focus win ', (w at: #id) printString]]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseMove: evt
	drag ifNil: [^ self].
	state
		ifNil: [dragRect := (drag at: 2) translateBy: ((evt position - dragFrom) / self scale) rounded]
		ifNotNil: [dragAt := evt position].
	self changed! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseUp: evt
	"Under pwm: a tab let go where it was pressed focuses its window; let go on another
	frame it is attached there (attach W F). Under rio: a click makes the window current, a
	drag moves it."
	| w target |
	drag ifNil: [^ self].
	w := drag.
	drag := nil.
	state ifNil: [
		(evt position dist: dragFrom) < 3
			ifTrue: [self wctl: w say: 'current']
			ifFalse: [self place: w say: 'move -minx ', dragRect left printString, ' -miny ', dragRect top printString. self restoreCurrent].
		^ self refresh].
	(evt position dist: dragFrom) < 4 ifTrue: [^ self wm: 'focus win ', (w at: #id) printString].
	target := self frameAt: evt position.
	(target notNil and: [(target at: #id) ~= (w at: #frame ifAbsent: [0])])
		ifTrue: [self wm: 'attach ', (w at: #id) printString, ' ', (target at: #id) printString]
		ifFalse: [
			message := 'drop a tab on another frame to attach it there'.
			self changed]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
tabMenu: w
	"Button 2 on a tab: what pwm can do to its window."
	| menu id |
	id := (w at: #id) printString.
	menu := MenuMorph new defaultTarget: self.
	menu addTitle: (self titleOf: w).
	#(#('focus' 'focus win ') #('tag' 'tag ') #('detach' 'detach ') #('close' 'close ')) do: [:m |
		menu add: m first target: self selector: #wm: argument: m last, id].
	menu popUpInWorld! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/2/2026'!
menuFor: w
	"Button 2 on a rio window."
	| menu |
	menu := MenuMorph new defaultTarget: self.
	menu addTitle: (self labelOf: w).
	#(('to the front' 'current') ('hide' 'hide') ('top' 'top') ('bottom' 'bottom')) do: [:m |
		menu add: (m at: 1) target: self selector: #wctl:say: argumentList: {w. m at: 2}].
	menu popUpInWorld! !

!P9RioMap methodsFor: 'pwm' stamp: 'hp9 12/2/2026'!
wm: aString
	"Write a command to pwm's ctl file (echo aString >/mnt/wm/ctl) and say so in the hint
	line. What it changes comes back as an event, and the map is drawn again."
	| err |
	err := P9Wm default ctl: aString.
	message := 'echo ', aString, ' >', (P9Wm default dir ifNil: ['/mnt/wm']), '/ctl', (err ifNil: [''] ifNotNil: ['   (', err, ')']).
	self refresh! !

!P9RioMap methodsFor: 'pwm' stamp: 'hp9 12/2/2026'!
wmTile
	"Tile the workspace's frames."
	self wm: 'layout tile'! !

!P9RioMap methodsFor: 'pwm' stamp: 'hp9 12/2/2026'!
wmFloat
	"Let the workspace's frames float."
	self wm: 'layout float'! !

!P9RioMap methodsFor: 'pwm' stamp: 'hp9 12/2/2026'!
wmSplay
	"Give each tab of the frame in front a frame of its own."
	self wm: 'splay'! !

!P9RioMap methodsFor: 'pwm' stamp: 'hp9 12/2/2026'!
wmJoinTagged
	"Gather the tagged windows as tabs of one frame."
	self wm: 'join_tagged'! !

!P9RioMap methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
place: w say: aString
	"rio moves and resizes only the current window: make w current, then send aString."
	| f |
	f := P9File named: '/dev/wsys/', (w at: 1), '/wctl'.
	[f ctl: 'current'. f ctl: aString]
		on: P9Error do: [:e | Transcript show: 'Rio Map: ', (self labelOf: w), ': ', e messageText; cr]! !

!P9RioMap methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
restoreCurrent
	"Give the keyboard back to this Squeak's window."
	ownId ifNotNil: [[(P9File named: '/dev/wsys/', ownId, '/wctl') ctl: 'current'] on: P9Error do: [:e | ]].
	self refresh! !

!P9RioMap methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
wctl: w say: aString
	[(P9File named: '/dev/wsys/', (w at: 1), '/wctl') ctl: aString]
		on: P9Error do: [:e | Transcript show: 'Rio Map: ', e messageText; cr. self flash].
	self refresh! !

!P9RioMap methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
tile
	"Tile the visible windows in a grid over the screen."
	| vis cols rows cw ch |
	vis := windows reject: [:w | w at: 5].
	vis isEmpty ifTrue: [^ self].
	cols := (vis size sqrt) ceiling.
	rows := (vis size / cols) ceiling.
	cw := screen width // cols.
	ch := screen height // rows.
	vis doWithIndex: [:w :i | | c r x y |
		c := (i - 1) \\ cols.
		r := (i - 1) // cols.
		x := screen left + (c * cw).
		y := screen top + (r * ch).
		self place: w say: 'resize -r ', x printString, ' ', y printString, ' ', (x + cw - 2) printString, ' ', (y + ch - 2) printString].
	self restoreCurrent! !

!P9RioMap methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
cascade
	"Stack the visible windows from the top left, each 32 pixels down and right."
	| vis w h |
	vis := windows reject: [:x | x at: 5].
	w := screen width * 6 // 10.
	h := screen height * 6 // 10.
	vis doWithIndex: [:win :i | | x y |
		x := screen left + (i - 1 * 32).
		y := screen top + (i - 1 * 32).
		self place: win say: 'resize -r ', x printString, ' ', y printString, ' ', (x + w) printString, ' ', (y + h) printString].
	self restoreCurrent! !

!P9File methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
readOnce
	"One read of up to 8 KB, as text: for files that answer a read with a message and do not end
	(rio's wctl hangs on its second read until the window changes)."
	| f |
	f := P9Fd open: path mode: Plan9 OREAD.
	^ [Plan9 fromUtf8: (f read: 8192)] ensure: [f close]! !

!P9File methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
peekHeader
	"The first 60 bytes as text (an image file's header: chan minx miny maxx maxy)."
	| f |
	f := P9Fd open: path mode: Plan9 OREAD.
	^ [(f read: 60) asString] ensure: [f close]! !

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
open
	"The welcome text, in a workspace. (Where it stands when Squeak starts is the desk's
	business: P9Desk started:.)"
	| w win |
	w := Workspace new.
	w contents: (Plan9 toSqueakLines: self text).
	w openLabel: 'Squeak on HyperPlan9'.
	win := World submorphs detect: [:m | (m isKindOf: SystemWindow) and: [m model == w]] ifNone: [nil].
	win ifNotNil: [
		win extent: (Plan9 scaled: 620 @ 470).
		win position: P9Desk area topLeft + P9Desk gap].
	^ win! !

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
showOnce
	"Open the welcome workspace, and the Sketchbook in front of it, the first time this image
	starts (run_squeak's startup script calls this once the fonts are set, so the windows are
	made with them)."
	| win |
	Shown == true ifTrue: [^ nil].
	Shown := true.
	win := self open.
	(Smalltalk at: #P9Sketchbook ifAbsent: [nil]) ifNotNil: [:c | c openAtCorner].
	^ win! !

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
resetShown
	Shown := nil! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/1/2026'!
scaled: aPoint
	"aPoint (a window size made for Squeak's stock 14-pixel text) for the text size in use, at most
	9/10 of the screen."
	| h |
	h := [Preferences standardDefaultTextFont height] on: Error do: [:e | 14].
	^ ((aPoint * ((h / 14.0) max: 1)) rounded min: (World extent * 0.9) rounded) max: aPoint // 2! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
rowHeight
	"The height of a line in a window that holds one line of text: a tag line, a field to type
	a path or a command in."
	^ TextStyle defaultFont height + 8! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
topRowLeaving: width
	"Layout frames for panes of a window with a line of fixed height (rowHeight) along its top
	or its bottom, and panes that share the rest. A window keeps its panes four pixels inside
	its edge and four pixels apart (SystemWindow>>addMorph:fullFrame: adds that to a frame's
	offsets, by its fractions); the numbers here allow for it.
	This one: the line along the top, but for width pixels at its right end."
	^ LayoutFrame
		fractions: (0 @ 0 corner: 1 @ 0)
		offsets: (0 @ 0 corner: (width = 0 ifTrue: [0] ifFalse: [(width + 4) negated]) @ (self rowHeight + 4))! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
topRowRight: width
	"The last width pixels of the line along the top."
	^ LayoutFrame
		fractions: (1 @ 0 corner: 1 @ 0)
		offsets: ((width + 8) negated @ 0 corner: 0 @ (self rowHeight + 4))! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
underTopRow: x0 to: x1
	"What is under the line along the top, from the fraction x0 of the width to x1."
	^ LayoutFrame
		fractions: (x0 @ 0 corner: x1 @ 1)
		offsets: (0 @ (self rowHeight + 4) corner: 0 @ 0)! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
bottomRowLeaving: width
	"The line along the bottom, but for width pixels at its right end."
	^ LayoutFrame
		fractions: (0 @ 1 corner: 1 @ 1)
		offsets: (0 @ (self rowHeight + 8) negated corner: (width = 0 ifTrue: [0] ifFalse: [(width + 4) negated]) @ 0)! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
bottomRowRight: width
	"The last width pixels of the line along the bottom."
	^ LayoutFrame
		fractions: (1 @ 1 corner: 1 @ 1)
		offsets: ((width + 8) negated @ (self rowHeight + 8) negated corner: 0 @ 0)! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
overBottomRow: x0 to: x1
	"What is over the line along the bottom."
	^ LayoutFrame
		fractions: (x0 @ 0 corner: x1 @ 1)
		offsets: (0 @ 0 corner: 0 @ (self rowHeight + 4) negated)! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
rowAt: y
	"A line of fixed height across the window, its top at the fraction y of the height (the
	Sketchbook's tag line, between its picture and its code)."
	^ LayoutFrame
		fractions: (0 @ y corner: 1 @ y)
		offsets: (0 @ 0 corner: 0 @ (self rowHeight + 4))! !

!Plan9 class methodsFor: 'ui' stamp: 'hp9 12/2/2026'!
underRowAt: y from: x0 to: x1
	"What is under the line at y, down to the bottom."
	^ LayoutFrame
		fractions: (x0 @ y corner: x1 @ 1)
		offsets: (0 @ (self rowHeight + 4) corner: 0 @ 0)! !

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
text
	^ 'Squeak on HyperPlan9

Squeak Smalltalk 4.5 runs here as a native 9front program, talking to Plan 9 the way Plan 9 programs do: through files and namespaces (Eckhardt, "Why Squeak on Plan 9 is Interesting").

It dresses as one too. Its colours are the window manager''s: change the theme of the desk and Squeak follows. A window is a card with its name on a tab, like the frames around it. The box on the tab is acme''s: it fills when there is text you have not accepted, and a click on it has the window''s menu. The cross closes. Drag the tab to move the window, an edge to resize it; Windows > Tile lays them out again, and they follow when Squeak''s own window changes size.

The Apps menu has:
- Sketchbook: drawings you change while they run; each is a method, and so a file
- Plan 9 Namespace: browse /dev, /net, /proc, /srv, /mnt/wm... and write ctl files
- Plan 9 Stats: live graphs from /dev/sysstat and /dev/swap
- Plan 9 Rc: an rc shell window
- Rio Map: the desk in miniature: workspaces, frames and their tabs. Click to go there, drag a tab onto a frame to attach it

Keys: Ctrl with a letter is Squeak''s command key: Ctrl-D do it, Ctrl-P print it, Ctrl-S accept, Ctrl-C Ctrl-V Ctrl-X copy, paste, cut (the snarf buffer, shared with rio and acme), Ctrl-. interrupt. Alt is left to the window manager. The mouse is Plan 9''s: button 2, or Ctrl-click, has the menu; button 3 has Morphic''s halo; the wheel scrolls what it is over.

From Smalltalk (select a line and do it, Ctrl-D; print it, Ctrl-P):
(P9File named: ''/dev/sysname'') contents.
Plan9 rc: ''ls -l /dev | sed 5q''.
(Plan9 dirList: ''/net'') collect: [:d | d name].
Plan9 ns.
P9Theme current.
P9Wm default ctl: ''theme dark''.
P9Desk tile.

Squeak serves itself as a file tree (squeakfs). In an rc window:
squeakfs    (mount it on /mnt/squeak)
st ''3 + 4''    (evaluate Smalltalk)
ls /mnt/squeak/classes | wc -l
cat /mnt/squeak/classes/Plan9/methods/files/open:mode:
acme /mnt/squeak/classes/P9Sketches/methods/sketches/tree    (Put: the Sketchbook draws it again)
cat /mnt/squeak/transcript    (follows the Transcript)
ls /mnt/squeak/windows; echo collapse >/mnt/squeak/windows/1/ctl

run_squeak -app Sketchbook (or Namespace, Rc, Stats, Map) starts one tool alone in the window, without this desk.
'! !

!P9TagMorph class methodsFor: 'instance creation' stamp: 'hp9 12/2/2026'!
on: anObject words: aSelector
	"A tag line for anObject. Its words are what anObject answers to aSelector: pairs of a
	word and the message a click on it sends, #(#('Up' #up) #('Refresh' #refresh))."
	^ self new setTarget: anObject words: aSelector status: nil! !

!P9TagMorph class methodsFor: 'instance creation' stamp: 'hp9 12/2/2026'!
on: anObject words: aSelector status: statusSelector
	"...and at its right end, muted, the string anObject answers to statusSelector."
	^ self new setTarget: anObject words: aSelector status: statusSelector! !

!P9TagMorph class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
fit: aString in: room
	"aString if it fits in room pixels. A path that does not loses its first directories
	(.../sketches/tree); nil when nothing of it fits."
	| font shown rest i |
	font := TextStyle defaultFont.
	shown := rest := aString.
	[(font widthOfString: shown) > room and: [(i := rest indexOf: $/ startingAt: 2) > 0]] whileTrue: [
		rest := rest copyFrom: i to: rest size.
		shown := '...', rest].
	^ (font widthOfString: shown) <= room ifTrue: [shown]! !

!P9TagMorph class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
widthOf: pairs
	"The room these words take in a tag line."
	| font |
	font := TextStyle defaultFont.
	^ pairs inject: 8 into: [:w :p | w + (font widthOfString: p first) + 12]! !

!P9TagMorph class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
draw: pairs in: r on: aCanvas lit: litSelector spots: aCollection
	"Draw a tag line in r: the bar's plane, the words from the left (the one that sends
	litSelector on a lit slab: the mouse is over it). Note each word in aCollection as {its
	rectangle. #word. its selector}. Answer where the words end."
	| t font x |
	t := P9Theme current.
	font := TextStyle defaultFont.
	aCanvas fillRectangle: r color: t barbg.
	x := r left + 4.
	pairs do: [:p | | wr |
		wr := x @ (r top + 1) extent: ((font widthOfString: p first) + 12) @ (r height - 2).
		p last == litSelector ifTrue: [aCanvas fillRectangle: wr color: t barhi].
		aCanvas
			drawString: p first
			at: (wr left + 6) @ (r top + (r height - font height // 2))
			font: font
			color: t bartext.
		aCollection add: {wr. #word. p last}.
		x := wr right].
	^ x! !

!P9TagMorph methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
initialize
	super initialize.
	self color: P9Theme current barbg.
	self extent: 200 @ Plan9 rowHeight! !

!P9TagMorph methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
setTarget: anObject words: aSelector status: statusSelector
	"(A model's tag line is drawn again when the model says it changed: its words, or what
	it says at its right end, may have.)"
	target := anObject.
	getWords := aSelector.
	getStatus := statusSelector.
	(target isKindOf: Model) ifTrue: [target addDependent: self]! !

!P9TagMorph methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
update: anAspect
	self changed! !

!P9TagMorph methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
words
	^ target perform: getWords! !

!P9TagMorph methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
themeChanged
	"P9Desk: the theme has changed."
	self color: P9Theme current barbg.
	self changed! !

!P9TagMorph methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"acme's tag: words to click, on the bar's plane, in a hairline; the status, muted, at
	the right."
	| t font x status |
	t := P9Theme current.
	spots := OrderedCollection new.
	x := self class draw: self words in: self bounds on: aCanvas lit: over spots: spots.
	status := getStatus ifNotNil: [target perform: getStatus].
	status ifNotNil: [
		font := TextStyle defaultFont.
		status := self class fit: status in: self right - 8 - (x + 8).
		status ifNotNil: [
			aCanvas
				drawString: status
				at: (self right - 8 - (font widthOfString: status)) @ (self top + (self height - font height // 2))
				font: font
				color: t barmuted]].
	aCanvas frameRectangle: self bounds width: 1 color: t barbord! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
wordAt: aPoint
	"The selector of the word drawn under aPoint, or nil."
	spots ifNil: [^ nil].
	^ (spots detect: [:s | s first containsPoint: aPoint] ifNone: [^ nil]) at: 3! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
hover: aPoint
	| w |
	w := self wordAt: aPoint.
	w == over ifFalse: [
		over := w.
		self changed]! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handlesMouseDown: anEvent
	^ true! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handlesMouseOver: anEvent
	^ true! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
handleMouseMove: anEvent
	"(Also with no button down: the word under the mouse lights.)"
	(anEvent anyButtonPressed or: [anEvent hand hasSubmorphs]) ifFalse: [self hover: anEvent position].
	^ super handleMouseMove: anEvent! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseEnter: anEvent
	self hover: anEvent position! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseLeave: anEvent
	over ifNotNil: [
		over := nil.
		self changed]! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseDown: anEvent
	pressed := self wordAt: anEvent position.
	self hover: anEvent position! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseMove: anEvent
	self hover: anEvent position! !

!P9TagMorph methodsFor: 'events' stamp: 'hp9 12/2/2026'!
mouseUp: anEvent
	"A word does what it says when the button is let go over it."
	| w |
	w := self wordAt: anEvent position.
	(w notNil and: [w == pressed]) ifTrue: [target perform: w].
	pressed := nil! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
systemFontPx
	"Line height of Plan 9's $font in pixels (first integer of the font file), else 1/52 of
	/dev/screen height, at least 16."
	| f txt toks n scr y0 y1 |
	f := Plan9 env: 'font'.
	(f notNil and: [f notEmpty]) ifTrue: [
		txt := [(P9File named: f) contents] on: P9Error do: [:e | nil].
		(txt notNil and: [txt notEmpty]) ifTrue: [
			toks := txt findTokens: Character separators.
			toks notEmpty ifTrue: [
				n := Integer readFrom: toks first readStream ifFail: [nil].
				(n notNil and: [n >= 8 and: [n <= 96]]) ifTrue: [^ n]]]].
	scr := [| fd b | fd := P9Fd open: '/dev/screen' mode: Plan9 OREAD.
		[b := fd read: 60] ensure: [fd close].
		Plan9 fromUtf8: b] on: P9Error do: [:e | nil].
	(scr notNil and: [scr notEmpty]) ifTrue: [
		toks := scr findTokens: Character separators.
		toks size >= 5 ifTrue: [
			y0 := Integer readFrom: (toks at: 3) readStream ifFail: [nil].
			y1 := Integer readFrom: (toks at: 5) readStream ifFail: [nil].
			(y0 notNil and: [y1 notNil and: [y1 > y0]]) ifTrue: [
				^ ((y1 - y0) // 52) max: 16]]].
	^ 16! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
applySystemFonts
	"Match Squeak's TrueType UI fonts to Plan 9's $font line height at image start, before
	Morphic paints frame 1 (so HiDPI panes never flash tiny 1x fonts before the workspace loads)."
	| px pt make |
	px := self systemFontPx.
	pt := (px * 7 / 10) rounded max: 9.
	([Preferences standardDefaultTextFont pointSize] on: Error do: [:e | 0]) = pt
		ifTrue: [^ self].
	make := [:family :size | | style f |
		style := TextStyle named: family.
		style isNil ifFalse: [
			f := style fontArray detect: [:x | x pointSize = size] ifNone: [nil].
			(f isNil and: [style fontArray first class name = #TTCFont])
				ifTrue: [f := style addNewFontSize: size].
			f isNil ifTrue: [
				f := style fontArray first.
				style fontArray do: [:x | (x pointSize - size) abs < (f pointSize - size) abs ifTrue: [f := x]]]].
		f].
	{	{#setSystemFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setListFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setMenuFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setWindowTitleFontTo:. #BitstreamVeraSans. pt. 1}.
		{#setCodeFontTo:. #BitstreamVeraSansMono. pt. 0}.
		{#setButtonFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setFlapsFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setHaloLabelFontTo:. #BitstreamVeraSans. pt. 0}.
		{#setEToysFontTo:. #BitstreamVeraSans. pt. 1}.
		{#setPaintBoxButtonFontTo:. #BitstreamVeraSans. pt. 1}.
		{#setBalloonHelpFontTo:. #BitstreamVeraSans. (pt * 0.85) rounded. 0}} do: [:spec | | font |
			font := make value: (spec at: 2) value: (spec at: 3).
			(font notNil and: [(spec at: 4) ~= 0]) ifTrue: [font := font emphasized: (spec at: 4)].
			font isNil ifFalse: [[Preferences perform: (spec at: 1) with: font] on: Error do: [:e | ]]]! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
install
	"Dress Squeak as a Plan 9 program, and keep it dressed: flat planes and hairlines in the
	window manager's colours, windows as index cards with their label on a tab (Smalltalk-80's
	window, and pwm's frame), scroll bars at the left, a bar of words. Done when this package
	is filed in and at every image start; the theme then follows the window manager (P9Wm)."
	self setPreferences.
	self blankBoxes.
	(P9Wm default dependents includes: self) ifFalse: [P9Wm default addDependent: self].
	self installBar.
	self apply! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
startUp: resuming
	"A new session (P9Wm, earlier in the list, has read the theme): switch Preferences to the
	HiDPI system fonts immediately (pure TextStyle/Preferences, safe before DisplayScreen
	finishes startUp), then sync display size and dress Morphic on the very first UI tick."
	resuming ifFalse: [^ self].
	Solo := nil.
	Extent := nil.
	Plan9 headless ifFalse: [self applySystemFonts].
	WorldState addDeferredUIMessage: [
		Plan9 headless ifFalse: [
			self applySystemFonts.
			[DisplayScreen checkForNewScreenSize] on: Error do: [:e | ].
			[World restoreMorphicDisplay] on: Error do: [:e | ]].
		self install.
		self worldChanged]! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
update: aspect
	"P9Wm: the window manager has changed its theme."
	aspect == #theme ifTrue: [self apply]! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
setPreferences
	"No gradients, shadows, rounded corners or icons; narrow scroll bars at the left with no
	buttons; the keyboard goes where the mouse is, as in acme (and so does the wheel: wheel:)."
	#(	#(menuAppearance3d false) #(roundedWindowCorners false) #(roundedMenuCorners false)
		#(gradientMenu false) #(gradientScrollBars false) #(alternativeWindowBoxesLook false)
		#(scrollBarsNarrow true) #(scrollBarsOnRight false) #(scrollBarsWithoutMenuButton true)
		#(menuColorFromWorld false) #(menuWithIcons false) #(mouseOverForKeyboardFocus true)
		#(fullScreenLeavesDeskMargins false)) do: [:p |
			(Preferences preferenceAt: p first ifAbsent: [nil]) ifNotNil: [
				Preferences setPreference: p first toValue: p last]].
	"The mouse is Plan 9's, which is Smalltalk-80's: button 2 has the menu, button 3 the halo.
	(Stock Squeak swaps them, for a PC's right button. Ctrl with button 1 is button 2: the VM.)"
	InputSensor swapMouseButtons: false.
	PluggableButtonMorph roundedButtonCorners: false.
	FillInTheBlankMorph roundedDialogCorners: false.
	SystemWindow hideExpandButton: true.
	SystemWindow doubleClickOnLabelToExpand: true.
	CornerGripMorph drawCornerResizeHandles: false.
	SHTextStylerST80 subduedSyntaxHighlights: true! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
blankBoxes
	"A window's boxes are places to click; what shows there is drawn with the tab
	(drawWindow:on:), in the theme. Scale their hit area with the title font height."
	| pool fh sz |
	fh := [Preferences windowTitleFont height] on: Error do: [:e | 14].
	sz := ((fh * 75 // 100) max: 10).
	(Blank notNil and: [Blank width = sz]) ifFalse: [Blank := Form extent: sz @ sz depth: 32].
	pool := SystemWindow classPool.
	(pool at: #CloseBoxImage ifAbsent: [nil]) == Blank ifTrue: [^ self].
	#(CloseBoxImage MenuBoxImage ExpandBoxImage CollapseBoxImage) do: [:n |
		(pool includesKey: n) ifTrue: [pool at: n put: Blank]].
	self windows do: [:w | w replaceBoxes]! !

!P9Desk class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
installBar
	"Squeak's bar of menus as a tag line: the words, and nothing else (P9WorldBar). Rebuild
	when the menu font size changed (e.g. launching on a HiDPI display)."
	| bar mh |
	bar := self bar.
	mh := [Preferences standardMenuFont height] on: Error do: [:e | 14].
	((TheWorldMainDockingBar instance isKindOf: P9WorldBar)
		and: [bar notNil and: [(bar valueOfProperty: #p9MenuH) = mh]]) ifTrue: [^ self].
	World mainDockingBars do: [:b | b delete].
	TheWorldMainDockingBar instance: P9WorldBar new.
	self bar ifNotNil: [:b | b setProperty: #p9MenuH toValue: mh]! !

!P9Desk class methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
generation
	"Counts the times the theme was applied: a morph dressed for an earlier one is dressed
	again when it is next drawn or comes to the front."
	^ Generation ifNil: [Generation := 1]! !

!P9Desk class methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
apply
	"Dress everything in the current theme (P9Theme current)."
	| t |
	t := P9Theme current.
	Generation := self generation + 1.
	self setParameters: t.
	self styleCode: t.
	World color: t bg.
	self bar ifNotNil: [:b | b dress].
	self windows do: [:w | self dress: w].
	World allMorphsDo: [:m |
		(m respondsTo: #themeChanged) ifTrue: [m themeChanged].
		((m isKindOf: PluggableTextMorphPlus) and: [m okToStyle and: [m styler notNil]])
			ifTrue: [m styler styleInBackgroundProcess: m textMorph contents]].
	World changed! !

!P9Desk class methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
setParameters: t
	"Menus as pwm's popups (the bar's plane, a hairline in the accent, the selection a lit
	slab); selections on paper in the paper's highlight."
	#(	#(menuColor barbg) #(menuBorderColor accent) #(menuLineColor barbord)
		#(menuSelectionColor barhi) #(menuTitleColor #'barhi_inact') #(menuTitleBorderColor barbord)
		#(defaultWorldColor bg) #(insertionPointColor wintext) #(keyboardFocusColor actbord)
		#(textHighlightColor winhigh)) do: [:p |
			Preferences setParameter: p first to: (t at: p last)].
	Preferences setParameter: #menuBorderWidth to: 1.
	Preferences setParameter: #menuTitleBorderWidth to: 0.
	LazyListMorph listSelectionColor: t winhigh.
	LazyListMorph listSelectionTextColor: t wintext.
	"(the colour under the mouse has a preference but no setter)"
	LazyListMorph classPool at: #ListPreSelectionColor put: (t winhigh mixed: 0.45 with: t winbg)! !

!P9Desk class methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
styleCode: t
	"Shout's colours for this paper: its subdued table, with black as the paper's text colour
	and the hues lifted on dark paper. (Every row keeps a colour: the styler needs one for
	#default.)"
	| table |
	table := SHTextStylerST80 subduedStyleTable collect: [:row | | c |
		c := row size >= 2 ifTrue: [row at: 2] ifFalse: [nil].
		c ifNotNil: [
			c := Color colorFrom: c.
			c := (c = Color black) ifTrue: [t wintext] ifFalse: [t tone: c]].
		row size >= 2
			ifTrue: [(Array with: row first with: c), (row allButFirst: 2)]
			ifFalse: [row]].
	SHTextStylerST80 styleTable: table! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dress: w
	"A window in the theme: whenever Squeak would set its stripes (it comes to the front, goes
	behind, is rebuilt), and for every window when the theme changes. The window in front is a
	lit slab with the outline of the focused frame, the others unlit."
	| t front |
	t := P9Theme current.
	front := w isActive.
	w color: (front ifTrue: [t barhi] ifFalse: [t barhiInact]).
	w borderWidth = 1 ifFalse: [w borderWidth: 1].
	w borderColor: (front ifTrue: [t actbord] ifFalse: [t inactbord]).
	self arrangeTab: w front: front.
	"(Its panes once more the first time this is asked with the window in the world: what
	builds a window colours its lists after it has added them.)"
	((w valueOfProperty: #p9Gen) = self generation
		and: [(w valueOfProperty: #p9Panes) == (w instVarNamed: 'paneMorphs')
		and: [w world isNil or: [w hasProperty: #p9Opened]]])
			ifFalse: [
				w world ifNotNil: [w setProperty: #p9Opened toValue: true].
				self dressPanes: w].
	self syncLabel.
	w changed! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
arrangeTab: w front: front
	"The parts of the tab, left to right: the tag box (the window's menu), the title, the
	cross (close). Expand is a double click on the title, collapse is in the menu."
	| t area label menu close |
	t := P9Theme current.
	area := w instVarNamed: 'labelArea'.
	area ifNil: [^ self].
	label := w instVarNamed: 'label'.
	menu := w instVarNamed: 'menuBox'.
	close := w instVarNamed: 'closeBox'.
	#('expandBox' 'collapseBox') do: [:n |
		(w instVarNamed: n) ifNotNil: [:b | b owner ifNotNil: [b delete]]].
	label ifNotNil: [| width |
		label color: (front ifTrue: [t bartext] ifFalse: [t barmuted]).
		label hResizing == #rigid ifFalse: [label hResizing: #rigid].
		"as wide as its words, and no wider than the window has room for"
		width := (label fontToUse widthOfString: label contents) min: (w width - 56 max: 16).
		label width = width ifFalse: [label width: width]].
	(menu notNil and: [menu owner == area and: [area submorphs first ~~ menu]])
		ifTrue: [area addMorphFront: menu].
	(close notNil and: [close owner == area and: [area submorphs last ~~ close]])
		ifTrue: [area addMorphBack: close].
	(w hasProperty: #p9Solo) ifTrue: [area visible ifTrue: [area hide]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressPanes: w
	"What is in a window: paper, text, lists, scroll bars. (Whenever a pane is added, a window
	makes it white with a grey line around: SystemWindow>>addPaneSplitters has this done
	again.)"
	w setProperty: #p9Gen toValue: self generation.
	w setProperty: #p9Panes toValue: (w instVarNamed: 'paneMorphs').
	w paneMorphs do: [:p | self dressPane: p].
	w allMorphsDo: [:m | self dressPart: m]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressPane: p
	"A pane stands in the window's ring with one hairline around it. A plain container (a
	row of buttons) is a piece of the bar's plane."
	| t |
	t := P9Theme current.
	(p respondsTo: #themeChanged) ifTrue: [^ p themeChanged].
	(p isKindOf: PluggableButtonMorph) ifTrue: [^ self].
	(p isKindOf: ScrollPane) ifTrue: [^ p borderWidth: 1; borderColor: t barbord].
	(#(#AlignmentMorph #PluggablePanelMorph #RectangleMorph #BorderedMorph #Morph) includes: p class name)
		ifTrue: [p color: t barbg; borderWidth: 0]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressPart: m
	"Anything inside a window (or a dialog), at any depth."
	| t |
	t := P9Theme current.
	(m isKindOf: ScrollPane) ifTrue: [
		m color: t winbg.
		#('scrollBar' 'hScrollBar') do: [:n |
			(m instVarNamed: n) ifNotNil: [:bar | bar sliderColor: t winbg]]].
	(m isKindOf: PluggableTextMorph) ifTrue: [m textMorph ifNotNil: [:tm | tm color: t wintext]].
	(m isKindOf: PluggableListMorph) ifTrue: [m listMorph color: t wintext].
	(m isKindOf: SimpleHierarchicalListMorph) ifTrue: [
		m scroller submorphsDo: [:item | (item isKindOf: StringMorph) ifTrue: [item color: t wintext]]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressButton: b
	"A button's words are the bar's text. (PluggableButtonMorph>>drawOn: asks, once per
	theme.)"
	| t |
	t := P9Theme current.
	b setProperty: #p9Gen toValue: self generation.
	b allMorphsDo: [:m | (m isKindOf: StringMorph) ifTrue: [m color: t bartext]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressMenu: m
	"A menu made before the theme changed (the bar's menus are kept), and any menu's title."
	| t |
	t := P9Theme current.
	m setProperty: #p9Gen toValue: self generation.
	m color: t barbg; borderWidth: 1; borderColor: t accent.
	m submorphsDo: [:s |
		(s isKindOf: AlignmentMorph) ifTrue: [
			s color: t barhiInact; borderWidth: 0.
			s allMorphsDo: [:x | (x isKindOf: StringMorph) ifTrue: [x color: t bartext]]]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
dressDialog: d
	"A dialog (fill in the blank, confirm): the bar's plane, its field paper."
	| t |
	t := P9Theme current.
	d setProperty: #p9Gen toValue: self generation.
	d useSquareCorners; hasDropShadow: false.
	d color: t barbg; borderWidth: 1; borderColor: t accent.
	d allMorphsDo: [:m |
		m == d ifFalse: [
			"a title row (a gradient), buttons in traffic-light colours"
			((m isKindOf: AlignmentMorph) and: [m owner == d and: [m color isTransparent not]])
				ifTrue: [m color: t barhiInact; borderWidth: 0].
			(m isKindOf: SimpleButtonMorph)
				ifTrue: [m useSquareCorners; color: t barhiInact; borderWidth: 1; borderColor: t barbord].
			((m isKindOf: StringMorph) and: [(m isKindOf: MenuItemMorph) not]) ifTrue: [m color: t bartext].
			(m isKindOf: TextMorph) ifTrue: [
				m color: ((m owner notNil and: [m owner owner isKindOf: ScrollPane]) ifTrue: [t wintext] ifFalse: [t bartext])].
			self dressPart: m.
			(m isKindOf: ScrollPane) ifTrue: [m borderWidth: 1; borderColor: t barbord]]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
isModified: w
	"Has a text pane of the window edits that were not accepted? (acme's dirty box.)"
	^ (w instVarNamed: 'paneMorphs') anySatisfy: [:p | self isModifiedPane: p]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
isModifiedPane: p
	"A text pane with edits to accept. (Not one that only shows what was printed, the
	Transcript or a shell's output: Squeak counts each line printed there as an edit.)"
	^ (p isKindOf: PluggableTextMorph)
		and: [p hasUnacceptedEdits and: [(p instVarNamed: 'setTextSelector') notNil]]! !

!P9Desk class methodsFor: 'windows' stamp: 'hp9 12/2/2026'!
adornmentColorFor: aColor
	"Squeak marks a pane with unaccepted edits in orange; here the mark is the theme's
	`modified' colour, as in the tab's box. Conflicts stay red."
	^ (aColor = Color orange or: [aColor = Color yellow])
		ifTrue: [P9Theme current modbox]
		ifFalse: [P9Theme current tone: aColor]! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
bodyOf: w
	"The card: the window without the row its tab stands in."
	| b th |
	b := w bounds.
	w isCollapsed ifTrue: [^ b].
	th := w labelHeight.
	th = 0 ifTrue: [^ b].
	^ b left @ (b top + th) corner: b bottomRight! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
tabRightOf: w
	"Where the tab ends: just past its last part."
	| last b |
	b := w bounds.
	last := w instVarNamed: 'closeBox'.
	(last isNil or: [last owner isNil]) ifTrue: [last := w instVarNamed: 'label'].
	(last isNil or: [last owner isNil]) ifTrue: [^ b right].
	^ (last right + 4 max: b left + 40) min: b right! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
window: w missedBy: anEvent
	"Is the event beside the tab, where the window is not?"
	| p body |
	(anEvent isMouse or: [anEvent isDropEvent]) ifFalse: [^ false].
	p := anEvent position.
	body := self bodyOf: w.
	^ p y < body top and: [p x >= (self tabRightOf: w) and: [w bounds containsPoint: p]]! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawWindow: w on: aCanvas
	"An index card: the body a slab with a one-pixel outline (the panes stand in it, four
	pixels in: pwm's ring), the label on a tab at its left shoulder, and beside the tab
	nothing: the desk shows. A collapsed window is its tab alone."
	| t b front slab line body tab |
	t := P9Theme current.
	b := w bounds.
	(w hasProperty: #p9Solo) ifTrue: [^ aCanvas fillRectangle: b color: t barbord].
	(w valueOfProperty: #p9Panes) == (w instVarNamed: 'paneMorphs')
		ifFalse: ["panes were added since it was dressed"
			w setProperty: #p9Panes toValue: (w instVarNamed: 'paneMorphs').
			WorldState addDeferredUIMessage: [w world ifNotNil: [self dressPanes: w]]].
	front := w isActive.
	slab := front ifTrue: [t barhi] ifFalse: [t barhiInact].
	line := front ifTrue: [t actbord] ifFalse: [t inactbord].
	body := self bodyOf: w.
	aCanvas frameAndFillRectangle: body fillColor: slab borderWidth: 1 borderColor: line.
	body top > b top ifTrue: [| right |
		right := self tabRightOf: w.
		(w valueOfProperty: #p9Tab) = right ifFalse: [
			"the tab is longer or shorter than it was (a new label): draw the window whole"
			w setProperty: #p9Tab toValue: right.
			WorldState addDeferredUIMessage: [w changed]].
		tab := b topLeft corner: right @ (body top + 1).
		aCanvas fillRectangle: tab color: slab.
		aCanvas fillRectangle: (tab topLeft extent: tab width @ 1) color: line.
		aCanvas fillRectangle: (tab topLeft extent: 1 @ tab height) color: line.
		aCanvas fillRectangle: ((tab right - 1) @ tab top extent: 1 @ tab height) color: line].
	self drawTabPartsOf: w on: aCanvas front: front! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawTabPartsOf: w on: aCanvas front: front
	"acme's tag box at the left (its core fills when text in the window is modified), a cross
	at the right — scaled with the window title font height so HiDPI stays sharp."
	| t menu close c ink fh bs half cs cw |
	t := P9Theme current.
	fh := [Preferences windowTitleFont height] on: Error do: [:e | 14].
	bs := ((fh * 55 // 100) max: 11) bitOr: 1.
	half := bs // 2.
	cs := (fh // 5) max: 3.
	cw := fh >= 20 ifTrue: [2] ifFalse: [1].
	menu := w instVarNamed: 'menuBox'.
	(menu notNil and: [menu owner notNil]) ifTrue: [
		c := menu bounds center.
		aCanvas
			frameAndFillRectangle: (c - (half @ half) extent: bs @ bs)
			fillColor: ((self isModified: w) ifTrue: [t modbox] ifFalse: [t barbg])
			borderWidth: 2
			borderColor: t tagbox].
	close := w instVarNamed: 'closeBox'.
	(close notNil and: [close owner notNil]) ifTrue: [
		c := close bounds center.
		ink := front ifTrue: [t bartext] ifFalse: [t barmuted].
		aCanvas line: c - (cs @ cs) to: c + (cs @ cs) width: cw color: ink.
		aCanvas line: c + (cs negated @ cs) to: c + (cs @ cs negated) width: cw color: ink]! !

!P9Desk class methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
framePane: aMorph on: aCanvas
	"A morph of our own that stands as a pane of a window has the hairline around it that the
	text panes have. (Each calls this at the end of its drawOn:.)"
	(aMorph owner isKindOf: SystemWindow) ifFalse: [^ self].
	(aMorph owner hasProperty: #p9Solo) ifTrue: [^ self].
	aCanvas frameRectangle: aMorph bounds width: 1 color: P9Theme current barbord! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
bar
	^ World submorphs detect: [:m | m isKindOf: P9BarMorph] ifNone: [nil]! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
windows
	^ World submorphs select: [:m | m isKindOf: SystemWindow]! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
area
	"Where windows may be: the world, under the bar."
	| b bar |
	b := World bounds.
	bar := self bar.
	(bar notNil and: [bar visible]) ifTrue: [b := b withTop: bar bottom].
	^ b! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
gap
	"Between tiled windows, and around them: pwm's gap."
	^ 6! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
tile
	"Lay the open windows out to fill the world, as pwm tiles its frames: the first takes
	the larger part, the rest share what is left. In the order they stand, top to bottom
	then left to right."
	| ws |
	ws := (self windows reject: [:w | w isCollapsed]) asSortedCollection: [:a :b |
		a top < b top or: [a top = b top and: [a left <= b left]]].
	self tile: ws asArray! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
tile: someWindows
	"The windows, in this order, tiled: side by side in a wide world, stacked in a tall one
	(Squeak in half a screen, a column of pwm's)."
	| r |
	someWindows isEmpty ifTrue: [^ self].
	r := self area insetBy: self gap.
	someWindows with: (self split: r into: someWindows size) do: [:w :rect |
		w bounds: rect.
		w setProperty: #p9Tile toValue: w bounds]! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
split: r into: n
	"n rectangles filling r: a master (the left 56% of a wide r, the top of a tall one) and
	a stack of the others."
	| g wide master rest h out |
	g := self gap.
	n = 1 ifTrue: [^ {r}].
	wide := r width >= (r height * 5 // 4).
	wide
		ifTrue: [
			master := r withRight: r left + (r width * 56 // 100).
			rest := r withLeft: master right + g]
		ifFalse: [
			master := r withBottom: r top + (r height * (n = 2 ifTrue: [56] ifFalse: [44]) // 100).
			rest := r withTop: master bottom + g].
	out := OrderedCollection with: master.
	h := rest height - (n - 2 * g) // (n - 1).
	1 to: n - 1 do: [:i | | y |
		y := rest top + (i - 1 * (h + g)).
		out add: (rest left @ y corner: rest right @ (i = (n - 1) ifTrue: [rest bottom] ifFalse: [y + h]))].
	^ out asArray! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
isTiled
	"Are the windows still where tile put them?"
	| ws |
	ws := self windows reject: [:w | w isCollapsed].
	^ ws notEmpty and: [ws allSatisfy: [:w | (w valueOfProperty: #p9Tile) = w bounds]]! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
worldChanged
	"The world has a new size: the window Squeak draws in was resized, or pwm tiled it
	again. Windows that were tiled are tiled again; others are kept inside. (Sent by the bar
	when it is fitted to the world, P9BarMorph>>updateBounds; nothing to do when the size is
	the same.)"
	| area |
	World extent = Extent ifTrue: [^ self].
	Extent := World extent.
	Solo ifNotNil: [^ self fitSolo].
	self isTiled ifTrue: [^ self tile].
	area := self area.
	self windows do: [:w |
		w isCollapsed
			ifTrue: [w position: (w bounds translatedToBeWithin: area) topLeft]
			ifFalse: [w bounds: (w bounds translatedAndSquishedToBeWithin: area)]]! !

!P9Desk class methodsFor: 'events' stamp: 'hp9 12/2/2026'!
wheel: anEvent
	"The wheel reaches Squeak as Ctrl with the up or down arrow (so other VMs send it too),
	and stock Squeak scrolls the pane that has the keyboard. Here it scrolls the pane the
	mouse is over, in whichever window, clicked or not, as acme's and rio's does. Answer
	whether anEvent was the wheel over a pane that scrolls."
	| top pane |
	(anEvent isKeystroke and: [anEvent controlKeyPressed
		and: [anEvent keyValue = 30 or: [anEvent keyValue = 31]]]) ifFalse: [^ false].
	top := World submorphs
		detect: [:m | m visible and: [m fullContainsPoint: anEvent position]]
		ifNone: [^ false].
	pane := (top morphsAt: anEvent position) detect: [:m | m isKindOf: ScrollPane] ifNone: [^ false].
	^ pane scrollByKeyboard: anEvent! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
tick
	"Once a second, from the bar: what cannot be heard of any other way (and the world's
	size, in case it was not heard)."
	(Solo notNil and: [Solo world isNil]) ifTrue: [self unsolo].
	self worldChanged.
	self syncLabel! !

!P9Desk class methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
syncLabel
	"The name of Squeak's window in rio (and on its tab in pwm): squeak, and the window in
	front."
	| top |
	top := SystemWindow topWindow.
	P9Wm default label: ((top notNil and: [top world notNil and: [top isCollapsed not]])
		ifTrue: ['squeak: ', top label]
		ifFalse: ['squeak'])! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
started: appName
	"run_squeak's startup script, once the fonts are set: dress with them, then open the
	welcome workspace and the Sketchbook (the first time), tiled; or the one tool -app
	named, alone."
	| welcome |
	self install.
	(appName notNil and: [appName notEmpty]) ifTrue: [(self openSolo: appName) ifNotNil: [^ self]].
	welcome := P9Welcome showOnce.
	welcome ifNotNil: [self tileWelcome: welcome]! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
tileWelcome: welcome
	"The Sketchbook first (the larger part), the welcome text beside or under it."
	| sketch |
	sketch := self windows detect: [:w | w ~~ welcome] ifNone: [nil].
	self tile: (sketch ifNil: [{welcome}] ifNotNil: [{sketch. welcome}]).
	sketch ifNotNil: [sketch activate]! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
open: aName
	"Open a tool by its short name (Sketchbook, Namespace, Rc, Stats, Map, Welcome) or by
	the name of a class that answers to open. Answer its window, or nil."
	| key pair cls before made |
	key := aName asLowercase.
	pair := #(	#('sketchbook' #P9Sketchbook) #('namespace' #P9NamespaceBrowser) #('rc' #P9Rc)
				#('stats' #P9Stats) #('map' #P9RioMap) #('welcome' #P9Welcome))
		detect: [:p | p first = key] ifNone: [nil].
	cls := Smalltalk at: (pair ifNil: [aName asSymbol] ifNotNil: [pair last]) ifAbsent: [^ nil].
	(cls respondsTo: #open) ifFalse: [^ nil].
	before := self windows.
	made := cls open.
	(made isKindOf: SystemWindow) ifTrue: [^ made].
	^ self windows detect: [:w | (before includes: w) not] ifNone: [nil]! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
openSolo: aName
	"One tool filling Squeak's window: no bar, no tab, no desk. The window manager's frame
	is its frame, its tab says what it is."
	| w |
	w := self open: aName.
	w ifNil: [^ nil].
	self solo: w.
	^ w! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
solo: w
	Solo := w.
	w setProperty: #p9Solo toValue: true.
	self bar ifNotNil: [:b | b hide].
	w removeCornerGrips.
	w beSticky.
	w layoutChanged.
	w activate.
	self dress: w.
	self fitSolo! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
fitSolo
	"The tool fills Squeak's window: of the ring a window keeps around its panes, one pixel
	shows, a hairline inside the window manager's frame."
	Solo ifNotNil: [Solo bounds: (World bounds expandBy: 3)]! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
unsolo
	"The solo tool was closed (or is to be a window again): Squeak has its bar back."
	| w |
	w := Solo.
	Solo := nil.
	self bar ifNotNil: [:b | b show].
	(w notNil and: [w world notNil]) ifTrue: [
		w removeProperty: #p9Solo.
		(w instVarNamed: 'labelArea') ifNotNil: [:a | a show].
		w isSticky ifTrue: [w toggleStickiness].
		w addCornerGrips.
		w layoutChanged.
		self dress: w.
		self tile]! !

!P9Desk class methodsFor: 'starting' stamp: 'hp9 12/2/2026'!
solo
	^ Solo! !

!P9WorldBar methodsFor: 'construction' stamp: 'hp9 12/2/2026'!
createDockingBar
	"The bar as a tag line (P9BarMorph)."
	| bar |
	bar := P9BarMorph new.
	bar adhereToTop; borderWidth: 0.
	self fillDockingBar: bar.
	bar dress.
	^ bar! !

!P9WorldBar methodsFor: 'construction' stamp: 'hp9 12/2/2026'!
fillDockingBar: aDockingBar
	"The menus, as words. No search field, no clock, no full-screen button: the desk Squeak
	runs on has its own bar and clock, and its window manager makes windows full."
	aDockingBar addSpace: 2.
	self menusOn: aDockingBar.
	aDockingBar addSpacer.
	aDockingBar
		setProperty: #mainDockingBarTimeStamp
		toValue: self class timeStamp! !

!P9WorldBar methodsFor: 'construction' stamp: 'hp9 12/2/2026'!
squeakMenuOn: aDockingBar
	"The first menu, under the word Squeak (not a picture of a mouse)."
	aDockingBar addItem: [:item |
		item
			contents: 'Squeak';
			addSubMenu: [:menu |
				self
					aboutMenuItemOn: menu;
					updateMenuItemOn: menu.
				menu addLine.
				self
					saveMenuItemOn: menu;
					saveAsMenuItemOn: menu;
					saveAsNewVersionMenuItemOn: menu.
				menu addLine.
				self
					saveAndQuitMenuItemOn: menu;
					quitMenuItemOn: menu]]! !

!P9WorldBar methodsFor: 'construction' stamp: 'hp9 12/2/2026'!
listWindowsOn: menu
	"The Windows menu: Tile, and the windows by name (no chips of colour: every window is in
	the theme's)."
	| windows |
	menu addItem: [:item |
		item
			contents: 'Tile';
			target: P9Desk;
			selector: #tile].
	menu addLine.
	windows := self allVisibleWindows asSortedCollection: [:a :b | a label <= b label].
	windows ifEmpty: [
		menu addItem: [:item |
			item
				contents: 'No Windows' translated;
				isEnabled: false]].
	windows do: [:each |
		menu addItem: [:item |
			item
				contents: (self windowMenuItemLabelFor: each);
				target: each;
				selector: #comeToFront;
				subMenuUpdater: self
				selector: #windowMenuFor:on:
				arguments: {each};
				action: [each activateAndForceLabelToShow; expand]]]! !

!P9BarMorph methodsFor: 'theme' stamp: 'hp9 12/2/2026'!
dress
	self autoGradient: false.
	self color: P9Theme current barbg.
	self borderWidth: 0.
	self changed! !

!P9BarMorph methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"The bar's plane, and one rule under it."
	| t |
	t := P9Theme current.
	aCanvas fillRectangle: self bounds color: t barbg.
	aCanvas fillRectangle: (self left @ (self bottom - 1) extent: self width @ 1) color: t barbord! !

!P9BarMorph methodsFor: 'layout' stamp: 'hp9 12/2/2026'!
updateBounds
	"The bar is fitted to the world again: when the world is laid out, and at once when the
	display has a new size (PasteUpMorph>>restoreMainDockingBarDisplay), before any event
	comes. That is how the desk hears that Squeak's window was resized."
	super updateBounds.
	P9Desk worldChanged! !

!P9BarMorph methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
wantsSteps
	^ true! !

!P9BarMorph methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
stepTime
	^ 1000! !

!P9BarMorph methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
step
	P9Desk tick! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
setStripeColorsFrom: paneColor
	"(Plan 9 desk: no stripes, no gradient. The window is dressed in the theme.)"
	P9Desk dress: self! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk: an index card with its label on a tab.)"
	P9Desk drawWindow: self on: aCanvas! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
areasRemainingToFill: aRectangle
	"(Plan 9 desk: only the card is opaque. Beside the tab, what is behind shows.)"
	^ aRectangle areasOutside: (P9Desk bodyOf: self)! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
rejectsEvent: anEvent
	"(Plan 9 desk: a point beside the tab is not in the window.)"
	^ (super rejectsEvent: anEvent) or: [P9Desk window: self missedBy: anEvent]! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
labelHeight
	"Answer the height for the window label.  The standard behavior is at bottom; a hook is provided so that models can stipulate other heights, in support of various less-window-looking demos.
	(Plan 9 desk: none for the one tool that fills Squeak's window, P9Desk solo:.)"

	| aHeight |
	(self hasProperty: #p9Solo) ifTrue: [^ 0].
	(model notNil and: [model respondsTo: #desiredWindowLabelHeightIn:]) ifTrue:
		[(aHeight := model desiredWindowLabelHeightIn: self) ifNotNil: [^ aHeight]].

	^ label ifNil: [0] ifNotNil:
		 [(label height + (self class borderWidth * 2)) max:
			(collapseBox ifNotNil: [collapseBox height] ifNil: [10])]! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
addPaneSplitters
	"(Plan 9 desk: a line of fixed height along the top or the bottom of a window, a tag line,
	has no splitter; the one tool that fills Squeak's window has no corners to drag; and the
	panes, which a window whitens as they are added, are dressed.)"
	self removePaneSplitters.
	self removeCornerGrips.

	(self hasProperty: #p9Solo) ifFalse: [self addCornerGrips].
	self addPaneVSplitters.
	self addPaneHSplitters.
	self splitters do: [:s | | f |
		f := s layoutFrame.
		(s splitsTopAndBottom
			ifTrue: [f topFraction = 0 or: [f topFraction = 1]]
			ifFalse: [f leftFraction = 0 or: [f leftFraction = 1]])
				ifTrue: [s delete]].

	self linkSubmorphsToSplitters.
	(self valueOfProperty: #p9Panes) == paneMorphs ifFalse: [P9Desk dressPanes: self]! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
buildWindowMenu
	"(Plan 9 desk: collapse and expand are here; the tab has no boxes for them.)"
	| aMenu |
	aMenu := MenuMorph new defaultTarget: self.
	aMenu add: 'change title...' translated action: #relabel.
	aMenu addLine.
	aMenu add: 'send to back' translated action: #sendToBack.
	aMenu add: 'make next-to-topmost' translated action: #makeSecondTopmost.
	aMenu addLine.
	self mustNotClose
		ifFalse:
			[aMenu add: 'make unclosable' translated action: #makeUnclosable]
		ifTrue:
			[aMenu add: 'make closable' translated action: #makeClosable].
	aMenu
		add: (self isSticky ifTrue: ['make draggable'] ifFalse: ['make undraggable']) translated
		action: #toggleStickiness.
	aMenu addLine.
	aMenu add: (self isCollapsed ifTrue: ['expand'] ifFalse: ['collapse']) translated action: #collapseOrExpand.
	self unexpandedFrame
		ifNil: [aMenu add: 'full screen' translated action: #expandBoxHit]
		ifNotNil: [aMenu add: 'original size' translated action: #expandBoxHit].
	aMenu add: 'tile all windows' translated target: P9Desk selector: #tile.
	^aMenu! !

!SystemWindow methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
makeMeVisible
	"(Plan 9 desk: the one tool that fills Squeak's window is where it should be: its ring
	is just outside the world, which is not being lost. The world asks this of every window
	whenever the display has a new size.)"
	(self hasProperty: #p9Solo) ifTrue: [^ self].
	self world extent > (0@0) ifFalse: [^ self].
	((self world bounds insetBy: (0@0 corner: self labelHeight asPoint))
		containsPoint: self position) ifTrue: [^ self "OK -- at least my top left is visible"].
	"window not on screen (probably due to reframe) -- move it now"
	self isCollapsed
		ifTrue: [self position: (RealEstateAgent assignCollapsePointFor: self)]
		ifFalse: [self position: (RealEstateAgent initialFrameFor: self initialExtent: self extent world: self world) topLeft]! !

!HandMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
sendKeyboardEvent: anEvent
	"Send the event to the morph currently holding the focus, or if none to the owner of the
	hand. (Plan 9: but the wheel scrolls the pane the mouse is over; P9Desk wheel:.)"
	([P9Desk wheel: anEvent] on: Error do: [:e | false]) ifTrue: [^ self].
	^ self
		sendEvent: anEvent
		focus: self keyboardFocus
		clear: [self keyboardFocus: nil]! !

!PluggableListMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
indicateUnfiltered
	"(Plan 9 desk: a list is on the theme's paper. This is sent whenever a list reads its
	items.)"
	self color: P9Theme current winbg! !

!PluggableListMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
indicateFiltered
	"(Plan 9 desk: a list that shows only what matches the letters typed is on a wash of the
	paper's highlight.)"
	| t |
	t := P9Theme current.
	self color: (t winhigh mixed: 0.4 with: t winbg)! !

!BalloonMorph class methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
string: str for: morph corner: cornerName
	"Make up and return a balloon for morph. Find the quadrant that
	clips the text the least, using cornerName as a tie-breaker. tk 9/12/97
	(Plan 9 desk: a flat note with straight edges, in the colours of the bar.)"
	| t tm vertices |
	t := P9Theme current.
	tm := self getTextMorph: str for: morph.
	tm color: t bartext.
	vertices := self getVertices: tm bounds.
	vertices := self
				getBestLocation: vertices
				for: morph
				corner: cornerName.
	^ self new color: t barbg;
		 setVertices: vertices;
		 beStraightSegments;
		 borderWidth: 1;
		 borderColor: t barbord;
		 addMorph: tm;
		 setTarget: morph! !

!ScrollBar methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
updateSliderColor: aColor
	"(Plan 9 desk.) A trough and a thumb, flat, as in acme and rio: the trough in the theme's
	window-border colour, the thumb paper. No buttons, no gradient; the pane's colour is not
	asked."
	| t |
	t := P9Theme current.
	slider color: t winbg.
	slider borderStyle: (BorderStyle width: 1 color: t winbord).
	self borderWidth: 0.
	self color: t winbord.
	pagingArea color: t winbord.
	pagingArea borderWidth: 0.
	{upButton. downButton. menuButton} do: [:b | b ifNotNil: [b hide]]! !

!PluggableButtonMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk.) A word on the bar's plane with a hairline around it; a lit slab while it
	is pressed or on, an unlit one under the mouse."
	| t fill |
	t := P9Theme current.
	(self valueOfProperty: #p9Gen) = P9Desk generation ifFalse: [P9Desk dressButton: self].
	fill := (showSelectionFeedback or: [color = onColor and: [onColor ~= offColor]])
		ifTrue: [t barhi]
		ifFalse: [(color = offColor or: [color = onColor]) ifTrue: [t barbg] ifFalse: [t barhiInact]].
	aCanvas frameAndFillRectangle: self bounds fillColor: fill borderWidth: 1 borderColor: t barbord! !

!MenuMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"Draw the menu. Add keyboard-focus feedback if appropriate
	(Plan 9 desk: in the theme, whenever the menu was made.)"

	(self valueOfProperty: #p9Gen) = P9Desk generation ifFalse: [P9Desk dressMenu: self].
	super drawOn: aCanvas.

	(ActiveHand notNil
			and: [ActiveHand keyboardFocus == self
			and: [self rootMenu hasProperty: #hasUsedKeyboard]])
		ifTrue: [
			aCanvas
				frameAndFillRectangle: self innerBounds
				fillColor: Color transparent
				borderWidth: Preferences menuBorderWidth
				borderColor: Preferences keyboardFocusColor
		].! !

!MenuItemMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk: the bar's text on the bar's plane, the selection a lit slab; an item that
	is off is muted. The item's own colour is not asked.)"
	| t stringColor stringBounds |
	t := P9Theme current.
	stringColor := isEnabled ifTrue: [t bartext] ifFalse: [t barmuted mixed: 0.55 with: t barbg].
	isSelected & isEnabled
		ifTrue: [aCanvas fillRectangle: self bounds color: t barhi].
	stringBounds := bounds.
	self hasIcon ifTrue: [
		| iconForm |
		iconForm := self iconForm.
		aCanvas
			translucentImage: iconForm
			at: stringBounds left @ (self top + (self height - iconForm height // 2)).
		stringBounds := stringBounds left: stringBounds left + iconForm width + 2 ].
	self hasMarker ifTrue: [
		stringBounds := stringBounds left: stringBounds left + self submorphBounds width + 8 ].
	stringBounds := stringBounds top: stringBounds top + stringBounds bottom - self fontToUse height // 2.
	aCanvas
		drawString: contents
		in: stringBounds
		font: self fontToUse
		color: stringColor.
	self hasSubMenu
		ifTrue: [| x y |
			x := self right - 9.
			y := self top + self bottom // 2.
			aCanvas
				drawPolygon: {x @ (y - 4). (x + 5) @ y. x @ (y + 4)}
				color: stringColor
				borderWidth: 0
				borderColor: stringColor]! !

!DockingBarItemMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk: a word of the tag line; lit while its menu is up.)"
	| t stringBounds |
	t := P9Theme current.
	(isSelected and: [ isEnabled ])
		ifTrue: [aCanvas fillRectangle: self bounds color: t barhi].
	stringBounds := bounds.
	stringBounds := stringBounds left: stringBounds left + self stringMargin.
	self hasIcon ifTrue: [
		| iconForm |
		iconForm := self iconForm.
		aCanvas
			translucentImage: iconForm
			at: stringBounds left @ (self top + (self height - iconForm height // 2)).
			stringBounds := stringBounds left: stringBounds left + iconForm width + 2 ].
	stringBounds := stringBounds top: stringBounds top + stringBounds bottom - self fontToUse height // 2.
	aCanvas
		drawString: contents
		in: stringBounds
		font: self fontToUse
		color: (isEnabled ifTrue: [t bartext] ifFalse: [t barmuted])! !

!PluggableTextMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
hasUnacceptedEdits: aBoolean
	"Set the hasUnacceptedEdits flag to the given value.
	(Plan 9 desk: the window's tab shows it too, as acme's tag box does.)"
	aBoolean == hasUnacceptedEdits ifFalse:
		[hasUnacceptedEdits := aBoolean.
		self changed.
		(self ownerThatIsA: SystemWindow) ifNotNil: [:w | w changed]].
	aBoolean ifFalse: [hasEditingConflicts := false]! !

!PluggableTextMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawFrameAdornment: aColor on: aCanvas
	"Indicate edit status for the text editor
	(Plan 9 desk: a small corner in the theme's colours, and only in a window, where it says
	which pane the box on the tab is about. A dialog's field has none.)"
	| c r |
	(self ownerThatIsA: SystemWindow) ifNil: [^ self].
	(aColor = Color orange and: [(P9Desk isModifiedPane: self) not]) ifTrue: [^ self].
	c := P9Desk adornmentColorFor: aColor.
	r := self innerBounds.
	aCanvas
		drawPolygon: {r topRight - (9 @ 0). r topRight. r topRight + (0 @ 9)}
		color: c
		borderWidth: 0
		borderColor: c! !

!FillInTheBlankMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk: in the theme.)"
	(self valueOfProperty: #p9Gen) = P9Desk generation ifFalse: [P9Desk dressDialog: self].
	super drawOn: aCanvas! !

!UserDialogBoxMorph methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"(Plan 9 desk: in the theme.)"
	(self valueOfProperty: #p9Gen) = P9Desk generation ifFalse: [P9Desk dressDialog: self].
	super drawOn: aCanvas! !

!EventSensor methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
inputSemaphore
	"(Plan 9 desk: allow WorldState>>interCyclePause: to sleep until input or next step.)"
	^ inputSemaphore! !

!WorldState class methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
addDeferredUIMessage: valuableObject
	"Queue a UI message and wake Morphic immediately if it is idling on inputSemaphore."
	self deferredUIMessages nextPut: valuableObject.
	(Sensor respondsTo: #inputSemaphore) ifTrue: [
		Sensor inputSemaphore ifNotNil: [:sema | sema signal]]! !

!WorldState methodsFor: '*Plan9-Apps-desk' stamp: 'hp9 12/2/2026'!
interCyclePause: milliSecs
	"(Plan 9 desk: when idle in GUI mode, sleep on Sensor>>inputSemaphore until the next
	scheduled step/alarm (up to 500 ms) instead of polling at 50 Hz. Any mouse, keyboard,
	resize, or deferred UI message wakes the cycle immediately; active interaction and
	headless runs keep the full MinCycleLapse rate.)"
	| currentTime wait sema nextDue |
	Plan9 headless ifTrue: [
		Preferences serverMode
			ifFalse: [
				(lastCycleTime notNil and: [CanSurrenderToOS ~~ false]) ifTrue: [
					currentTime := Time millisecondClockValue.
					wait := lastCycleTime + milliSecs - currentTime.
					(wait > 0 and: [wait <= milliSecs]) ifTrue: [
						(Delay forMilliseconds: wait) wait]]]
			ifTrue: [(Delay forMilliseconds: 50) wait].
		lastCycleTime := Time millisecondClockValue.
		CanSurrenderToOS := true.
		^ self].
	self class deferredUIMessages isEmpty ifFalse: [
		lastCycleTime := Time millisecondClockValue.
		CanSurrenderToOS := true.
		^ self].
	(lastCycleTime notNil and: [CanSurrenderToOS ~~ false]) ifTrue: [
		currentTime := Time millisecondClockValue.
		wait := lastCycleTime + milliSecs - currentTime.
		(wait > 0 and: [wait <= milliSecs]) ifTrue: [
			sema := (Sensor respondsTo: #inputSemaphore) ifTrue: [Sensor inputSemaphore] ifFalse: [nil].
			(sema notNil
				and: [sema isSignaled not
				and: [(ActiveHand isNil or: [ActiveHand anyButtonPressed not])
				and: [damageRecorder isNil or: [damageRecorder updateIsNeeded not]]]])
				ifTrue: [
					nextDue := 500.
					stepList isEmpty ifFalse: [
						nextDue := nextDue min: (stepList first scheduledTime - currentTime)].
					(alarms notNil and: [alarms isEmpty not]) ifTrue: [
						nextDue := nextDue min: (alarms first scheduledTime - currentTime)].
					wait := (nextDue max: wait) min: 500.
					sema waitTimeoutMSecs: wait]
				ifFalse: [
					(Delay forMilliseconds: wait) wait]]].
	lastCycleTime := Time millisecondClockValue.
	CanSurrenderToOS := true! !

"Register the apps in the Apps menu (and World > open...)."
TheWorldMenu registerOpenCommand: {'Squeak on HyperPlan9'. {P9Welcome. #open}. 'What is here, and squeakfs'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Namespace'. {P9NamespaceBrowser. #open}. 'Browse the Plan 9 namespace; write ctl files'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Stats'. {P9Stats. #open}. 'Live graphs from /dev/sysstat and /dev/swap'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Rc'. {P9Rc. #open}. 'An rc shell window'}.
TheWorldMenu registerOpenCommand: {'Rio Map'. {P9RioMap. #open}. 'The desk in miniature: pwm''s workspaces, frames and tabs; rio''s windows'}!

"Dress Squeak now, and whenever an image starts (after P9Wm, which reads the theme)."
Smalltalk addToStartUpList: P9Desk.
P9Desk install!
