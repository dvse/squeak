"Plan9-Apps: small Squeak applications built on Plan 9's files (HyperPlan9). Each is in the Apps
menu of the docking bar (and World > open...):

	Plan 9 Namespace   P9NamespaceBrowser: walk the namespace, read files, write ctl files
	Plan 9 Stats       P9Stats: stats(8) in Morphic, from /dev/sysstat and /dev/swap
	Plan 9 Rc          P9Rc: an rc shell window; output streams in while Squeak runs on
	Rio Map            P9RioMap: rio's windows (/dev/wsys) in miniature; drag one to move the real
	                   window, click to bring it to the front, Tile to tile them all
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
	instanceVariableNames: 'windows screen drag dragFrom dragRect message ownId'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Apps'!

Object subclass: #P9Welcome
	instanceVariableNames: ''
	classVariableNames: 'Shown'
	poolDictionaries: ''
	category: 'Plan9-Apps'!

!P9NamespaceBrowser class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	^ self openOn: '/'! !

!P9NamespaceBrowser class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
openOn: aPath
	^ ToolBuilder open: (self new setPath: aPath)! !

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
	contents := ''.
	self readEntries! !

!P9NamespaceBrowser methodsFor: 'building' stamp: 'hp9 12/1/2026'!
buildWith: builder
	| win kids button |
	win := builder pluggableWindowSpec new.
	win model: self; label: 'Plan 9 Namespace'; extent: (Plan9 scaled: 760 @ 520).
	kids := OrderedCollection new.
	kids add: (builder pluggableInputFieldSpec new
		model: self; getText: #path; setText: #path:; frame: (0 @ 0 corner: 1 @ 0.07); yourself).
	kids add: (builder pluggableListSpec new
		model: self; list: #entryList; getIndex: #entryIndex; setIndex: #entryIndex:;
		doubleClick: #enter; frame: (0 @ 0.07 corner: 0.38 @ 0.92); yourself).
	kids add: (builder pluggableTextSpec new
		model: self; getText: #contents; setText: #contents:; frame: (0.38 @ 0.07 corner: 1 @ 0.92); yourself).
	button := [:label :action :x0 :x1 |
		kids add: (builder pluggableButtonSpec new
			model: self; label: label; action: action; frame: (x0 @ 0.92 corner: x1 @ 1); yourself)].
	button value: 'Up' value: #up value: 0 value: 0.2.
	button value: 'Refresh' value: #refresh value: 0.2 value: 0.4.
	button value: 'Namespace' value: #showNamespace value: 0.4 value: 0.6.
	button value: 'Rc here' value: #rcHere value: 0.6 value: 0.8.
	button value: 'Help' value: #help value: 0.8 value: 1.
	win children: kids.
	^ builder build: win! !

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
	"Accept (cmd-s) writes the text to the selected file: as one message to a device or ctl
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
(/proc), services (/srv), and this Squeak too (squeakfs: /mnt/squeak). Click an entry to read it,
double-click a directory to enter it, type a path above to go there.

Edit the text and accept (cmd-s) to write it back. A file of length 0 is a device or ctl file:
the text is sent as one message, as echo would. Try /dev/label (this window''s title in rio),
/dev/wctl (resize -dx 900), or /env.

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

!P9Rc class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
openIn: aPath
	^ ToolBuilder open: (self new setDir: aPath)! !

!P9Rc methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setDir: aPath
	dir := aPath.
	input := ''.
	output := 'rc in Squeak. Type a command below and press return; Stop kills it.', String cr, String cr! !

!P9Rc methodsFor: 'building' stamp: 'hp9 12/1/2026'!
buildWith: builder
	| win kids |
	win := builder pluggableWindowSpec new.
	win model: self; label: 'Plan 9 Rc'; extent: (Plan9 scaled: 640 @ 420).
	kids := OrderedCollection new.
	kids add: (builder pluggableTextSpec new
		model: self; getText: #output; setText: nil; selection: #outputSelection;
		frame: (0 @ 0 corner: 1 @ 0.9); yourself).
	kids add: (builder pluggableInputFieldSpec new
		model: self; getText: #input; setText: #run:; frame: (0 @ 0.9 corner: 0.82 @ 1); yourself).
	kids add: (builder pluggableButtonSpec new
		model: self; label: 'Stop'; action: #stop; frame: (0.82 @ 0.9 corner: 1 @ 1); yourself).
	win children: kids.
	^ builder build: win! !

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

!P9Stats class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	^ (self new extent: (Plan9 scaled: 460 @ 330); yourself) openInWindowLabeled: 'Plan 9 Stats'! !

!P9Stats class methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
meters
	"label, sample key, fill color, line color, fixed maximum (nil: scale to the history)"
	^ {
		{'load %'. #load. Color r: 0.82 g: 0.93 b: 1.0. Color r: 0.2 g: 0.45 b: 0.75. 100}.
		{'syscalls/s'. #syscalls. Color r: 0.86 g: 1.0 b: 0.86. Color r: 0.2 g: 0.6 b: 0.3. nil}.
		{'context switches/s'. #ctxsw. Color r: 1.0 g: 0.95 b: 0.8. Color r: 0.7 g: 0.5 b: 0.1. nil}.
		{'interrupts/s'. #intr. Color r: 1.0 g: 0.88 b: 0.88. Color r: 0.7 g: 0.25 b: 0.25. nil}.
		{'page faults/s'. #faults. Color r: 0.93 g: 0.88 b: 1.0. Color r: 0.45 g: 0.3 b: 0.7. nil}.
		{'memory %'. #mem. Color r: 0.88 g: 0.97 b: 0.97. Color r: 0.15 g: 0.55 b: 0.55. 100}}! !

!P9Stats methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
initialize
	super initialize.
	self color: Color white.
	history := Dictionary new.
	self sample! !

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

!P9Stats methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
drawOn: aCanvas
	| meters rowH font y |
	aCanvas fillRectangle: self bounds color: Color white.
	meters := self class meters.
	rowH := self height // meters size.
	font := TextStyle defaultFont.
	y := self top.
	meters do: [:m | | r h max value |
		r := self left @ y corner: self right @ (y + rowH - 1).
		aCanvas fillRectangle: r color: (m at: 3).
		h := history at: (m at: 2) ifAbsent: [#()].
		max := (m at: 5) ifNil: [(h inject: 1 into: [:a :b | a max: b]) * 1.15].
		h size > 1 ifTrue: [| n x |
			n := h size min: r width // 2.
			x := r right - (n * 2).
			(h last: n) do: [:v | | top |
				top := r bottom - ((v / max) * (r height - 4)) rounded.
				aCanvas fillRectangle: (x @ top corner: (x + 2) @ r bottom) color: ((m at: 4) alpha: 0.55).
				x := x + 2]].
		value := h isEmpty ifTrue: ['…'] ifFalse: [h last rounded printString].
		aCanvas drawString: (m at: 1), '  ', value at: (r left + 6) @ (r top + 3) font: font color: (m at: 4) darker.
		aCanvas line: r bottomLeft to: r bottomRight width: 1 color: Color veryLightGray.
		y := y + rowH]! !

!P9RioMap class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	| map win buttons |
	map := self new.
	win := SystemWindow labelled: 'Rio Map'.
	buttons := AlignmentMorph newRow.
	buttons color: Color white; hResizing: #spaceFill; vResizing: #shrinkWrap; cellInset: 4; layoutInset: 3.
	#(('Tile' tile) ('Cascade' cascade) ('Refresh' refresh)) do: [:b |
		buttons addMorphBack: (SimpleButtonMorph new label: (b at: 1); target: map; actionSelector: (b at: 2); yourself)].
	win addMorph: buttons frame: (0 @ 0 corner: 1 @ 0.1).
	win addMorph: map frame: (0 @ 0.1 corner: 1 @ 1).
	win extent: (Plan9 scaled: 560 @ 420).
	^ win openInWorld! !

!P9RioMap methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
initialize
	super initialize.
	self color: (Color r: 0.97 g: 0.97 b: 0.95).
	windows := #().
	ownId := [(P9File named: '/dev/winid') contents withBlanksTrimmed] on: Error do: [:e | nil].
	self refresh! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
wantsSteps
	^ true! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
stepTime
	^ 1000! !

!P9RioMap methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
step
	drag ifNil: [self refresh]! !

!P9RioMap methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
refresh
	"rio's windows: /dev/wsys/n/wctl reads minx miny maxx maxy current|notcurrent visible|hidden.
	Read it once per open: rio answers the first read and blocks the next until the window changes."
	(P9File named: '/dev/wsys') isDirectory ifFalse: [
		message := 'Rio Map needs rio: run_squeak in a rio window.'.
		windows := #().
		^ self changed].
	message := nil.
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

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/1/2026'!
scale
	^ ((self width - 20) / (screen width max: 1)) min: ((self height - 20) / (screen height max: 1))! !

!P9RioMap methodsFor: 'geometry' stamp: 'hp9 12/1/2026'!
toMap: aRectangle
	| s o |
	s := self scale.
	o := self topLeft + (10 @ 10).
	^ (o + ((aRectangle topLeft - screen topLeft) * s)) rounded corner: (o + ((aRectangle bottomRight - screen topLeft) * s)) rounded! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
drawOn: aCanvas
	| font order |
	aCanvas fillRectangle: self bounds color: self color.
	font := TextStyle defaultFont.
	message ifNotNil: [^ aCanvas drawString: message at: self topLeft + (10 @ 10) font: font color: Color gray].
	aCanvas fillRectangle: (self toMap: screen) color: (Color r: 0.55 g: 0.62 b: 0.68).
	order := (windows reject: [:w | w at: 4]), (windows select: [:w | w at: 4]).
	order do: [:w | | r fill |
		(w at: 5) ifFalse: [
			r := (drag notNil and: [(drag at: 1) = (w at: 1)]) ifTrue: [self toMap: dragRect] ifFalse: [self toMap: (w at: 2)].
			fill := (w at: 4)
				ifTrue: [Color r: 1.0 g: 1.0 b: 0.92]
				ifFalse: [Color r: 0.93 g: 0.95 b: 0.98].
			(w at: 1) = ownId ifTrue: [fill := Color r: 0.9 g: 0.97 b: 0.9].
			aCanvas fillRectangle: r color: fill.
			aCanvas frameRectangle: r width: ((w at: 4) ifTrue: [2] ifFalse: [1]) color: ((w at: 4) ifTrue: [Color r: 0.2 g: 0.4 b: 0.7] ifFalse: [Color gray]).
			aCanvas clipBy: (r insetBy: 3) during: [:c |
				c drawString: (self labelOf: w) at: r topLeft + (4 @ 3) font: font color: Color black]]].
	(windows select: [:w | w at: 5]) ifNotEmpty: [:hidden |
		aCanvas drawString: 'hidden: ', ((hidden collect: [:w | self labelOf: w]) inject: '' into: [:a :b | a isEmpty ifTrue: [b] ifFalse: [a, ', ', b]])
			at: self bottomLeft + (10 @ -20) font: font color: Color gray]! !

!P9RioMap methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
labelOf: w
	| l |
	l := (w at: 3) withBlanksTrimmed.
	l isEmpty ifTrue: [l := 'window ', (w at: 1)].
	(w at: 1) = ownId ifTrue: [l := l, ' (this Squeak)'].
	^ l! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
handlesMouseDown: evt
	^ true! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
windowAt: aPoint
	"The topmost (current last) visible window under aPoint."
	| order |
	order := (windows reject: [:w | w at: 4]), (windows select: [:w | w at: 4]).
	^ order reverse detect: [:w | (w at: 5) not and: [(self toMap: (w at: 2)) containsPoint: aPoint]] ifNone: [nil]! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
mouseDown: evt
	| w |
	w := self windowAt: evt position.
	w ifNil: [^ self].
	evt yellowButtonPressed ifTrue: [^ self menuFor: w].
	drag := w.
	dragFrom := evt position.
	dragRect := w at: 2! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
mouseMove: evt
	drag ifNil: [^ self].
	dragRect := (drag at: 2) translateBy: ((evt position - dragFrom) / self scale) rounded.
	self changed! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
mouseUp: evt
	| w |
	drag ifNil: [^ self].
	w := drag.
	drag := nil.
	(evt position dist: dragFrom) < 3
		ifTrue: [self wctl: w say: 'current']
		ifFalse: [self place: w say: 'move -minx ', dragRect left printString, ' -miny ', dragRect top printString. self restoreCurrent].
	self refresh! !

!P9RioMap methodsFor: 'events' stamp: 'hp9 12/1/2026'!
menuFor: w
	| menu |
	menu := MenuMorph new defaultTarget: self.
	menu addTitle: (self labelOf: w).
	#(('to the front' 'current') ('hide' 'hide') ('top' 'top') ('bottom' 'bottom')) do: [:m |
		menu add: (m at: 1) target: self selector: #wctl:say: argumentList: {w. m at: 2}].
	menu popUpInWorld! !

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

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	| w win |
	w := Workspace new.
	w contents: (Plan9 toSqueakLines: self text).
	w openLabel: 'Squeak on HyperPlan9'.
	win := World submorphs detect: [:m | (m isKindOf: SystemWindow) and: [m model == w]] ifNone: [nil].
	win ifNotNil: [| bar |
		"under the bar of menus, at the left"
		bar := World submorphs detect: [:m | m isKindOf: DockingBarMorph] ifNone: [nil].
		win extent: (Plan9 scaled: 620 @ 470).
		win position: World topLeft + (4 @ ((bar ifNil: [0] ifNotNil: [bar height]) + 4))].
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

!P9Welcome class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
text
	^ 'Squeak on HyperPlan9

Squeak Smalltalk 4.5 runs here as a native 9front program, talking to Plan 9 the way Plan 9 programs do: through files and namespaces (Eckhardt, "Why Squeak on Plan 9 is Interesting").

The Apps menu (top bar) has:
- Sketchbook: drawings you change while they run; each is a method, and so a file
- Plan 9 Namespace: browse /dev, /net, /proc, /srv... and write ctl files
- Plan 9 Stats: live graphs from /dev/sysstat and /dev/swap
- Plan 9 Rc: an rc shell window
- Rio Map: rio''s windows in miniature; drag to move, click to raise, Tile

From Smalltalk (select a line and do it, cmd-d; print it, cmd-p):
(P9File named: ''/dev/sysname'') contents.
Plan9 rc: ''ls -l /dev | sed 5q''.
(P9File named: ''/dev/label'') ctl: ''Squeak!!''.
(Plan9 dirList: ''/net'') collect: [:d | d name].
Plan9 ns.

Squeak serves itself as a file tree (squeakfs). In an rc window:
squeakfs    (mount it on /mnt/squeak)
st ''3 + 4''    (evaluate Smalltalk)
ls /mnt/squeak/classes | wc -l
cat /mnt/squeak/classes/Plan9/methods/files/open:mode:
acme /mnt/squeak/classes/P9Sketches/methods/sketches/tree    (Put: the Sketchbook draws it again)
cat /mnt/squeak/transcript    (follows the Transcript)
ls /mnt/squeak/windows; echo collapse >/mnt/squeak/windows/1/ctl
'! !

"Register the apps in the Apps menu (and World > open...)."
TheWorldMenu registerOpenCommand: {'Squeak on HyperPlan9'. {P9Welcome. #open}. 'What is here, and squeakfs'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Namespace'. {P9NamespaceBrowser. #open}. 'Browse the Plan 9 namespace; write ctl files'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Stats'. {P9Stats. #open}. 'Live graphs from /dev/sysstat and /dev/swap'}.
TheWorldMenu registerOpenCommand: {'Plan 9 Rc'. {P9Rc. #open}. 'An rc shell window'}.
TheWorldMenu registerOpenCommand: {'Rio Map'. {P9RioMap. #open}. 'rio''s windows in miniature: drag, raise, tile'}!
