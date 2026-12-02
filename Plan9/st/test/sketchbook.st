"Plan9-Sketchbook, headless: the turtle, every sketch, and the window following its methods."
| log t settle mid |
log := FileStream forceNewFileNamed: '/work/o/sketchbook.st.log'.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
"Let the World run for ms milliseconds, and at least ten cycles: one slow cycle (a window's
first drawing) can take all of the time."
settle := [:ms | | end n | end := Time millisecondClockValue + ms. n := 0.
	[n < 10 or: [Time millisecondClockValue < end]] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait. n := n + 1]].
mid := [:form | form colorAt: form extent // 2].
Plan9 setUpImage.	"compiling must not stop to ask for initials"
t value: 'Sketchbook is registered' value: [
	TheWorldMenu registeredOpenCommands anySatisfy: [:spec | spec first = 'Sketchbook']].
t value: 'the turtle moves and turns' value: [| tu |
	tu := P9Turtle on: (Form extent: 200 @ 100 depth: 32).
	tu forward: 10; right: 90; forward: 5; left: 180; forward: 2.
	((tu position x - 3) abs < 0.001) and: [(tu position y - 10) abs < 0.001 and: [tu heading = -90]]].
t value: 'forward: draws, up does not' value: [| f tu |
	f := Form extent: 200 @ 100 depth: 32.
	tu := P9Turtle on: f.
	tu clear: Color white; pen: 2; color: Color red; forward: 20.
	tu up; goto: 40 @ 0; forward: 20.
	((f colorAt: 100 @ 40) = Color red) and: [(f colorAt: 140 @ 40) = Color white]].
t value: 'push and pop' value: [| tu |
	tu := P9Turtle on: (Form extent: 200 @ 100 depth: 32).
	tu push; forward: 10; right: 45; hue: 100; pop.
	(tu position = (0 @ 0)) and: [tu heading = 0 and: [[tu pop. false] on: Error do: [:e | true]]]].
t value: 'dot:, circle: and text: draw' value: [| f tu |
	f := Form extent: 200 @ 100 depth: 32.
	tu := P9Turtle on: f.
	tu clear: Color white; color: Color blue; dot: 10.
	tu goto: -50 @ 0; circle: 20; goto: 50 @ 0; text: 'MMM'.
	((f colorAt: 100 @ 50) = Color blue)
		and: [((38 to: 44) anySatisfy: [:x | (f colorAt: x @ 50) = Color blue])
		and: [(f colorAt: 50 @ 50) = Color white
		and: [(140 to: 160) anySatisfy: [:x | (44 to: 56) anySatisfy: [:y | ((f pixelValueAt: x @ y) bitAnd: 16rFFFFFF) ~= 16rFFFFFF]]]]]].
t value: 'label: puts text ahead of the turtle, clear of it' value: [| f tu ink |
	f := Form extent: 300 @ 100 depth: 32.
	tu := P9Turtle on: f.
	tu clear: Color white; color: Color blue; heading: 90; label: 'MMM'.
	ink := [:xs | xs anySatisfy: [:x | (30 to: 70) anySatisfy: [:y | ((f pixelValueAt: x @ y) bitAnd: 16rFFFFFF) ~= 16rFFFFFF]]].
	"heading right from the middle (150): the text is to the right of it, none on or left of it"
	(ink value: (152 to: 220)) and: [(ink value: (100 to: 150)) not and: [tu position = (0 @ 0)]]].
t value: 'fit: draws its block as large as the picture allows' value: [| f tu |
	f := Form extent: 200 @ 100 depth: 32.
	tu := P9Turtle on: f.
	tu clear: Color white; pen: 1; color: Color red.
	tu fit: [4 timesRepeat: [tu forward: 1; right: 90]].
	"a square 1 across, now 92 of the 100 and in the middle: its edges are 4 from top and bottom"
	((f colorAt: 100 @ 4) = Color red)
		and: [(f colorAt: 54 @ 50) = Color red
		and: [(f colorAt: 146 @ 50) = Color red
		and: [(f colorAt: 100 @ 50) = Color white and: [tu position = (0 @ 0)]]]]].
t value: 'clear:to: is a gradient' value: [| f tu |
	f := Form extent: 60 @ 100 depth: 32.
	tu := P9Turtle on: f.
	tu clear: Color white to: Color black.
	(f colorAt: 30 @ 2) luminance > 0.9 and: [(f colorAt: 30 @ 97) luminance < 0.1]].
t value: 'random: is the same on every run' value: [| a b |
	a := (1 to: 20) collect: [:i | (P9Turtle on: (Form extent: 8 @ 8 depth: 32)) random: 100].
	b := P9Turtle on: (Form extent: 8 @ 8 depth: 32).
	b := (1 to: 20) collect: [:i | b random: 100].
	(a asSet size = 1) and: [b asSet size > 5 and: [b allSatisfy: [:n | n between: 1 and: 100]]]].
"(the stock image's bitmap font takes a second to make its colors for a new text color: here
the time limit is not what is tested)"
P9Sketchbook timeLimit: 30000.
(P9Sketches organization listAtCategoryNamed: 'sketches') asSortedCollection do: [:sel |
	t value: 'the sketch ', sel, ' draws' value: [| m f |
		m := P9SketchMorph new.
		m extent: 320 @ 200.
		m show: sel; run.
		f := m form.
		m failure isNil
			ifTrue: [| first | first := f bits first. f bits anySatisfy: [:w | w ~= first]]
			ifFalse: [m failure]]].
t value: 'there are the eight sketches' value: [
	#(clock dragon hello processes rose snowflake sunflower tree) allSatisfy: [:s | P9Sketches includesSelector: s]].
t value: 'processes reads /proc' value: [| m |
	m := P9SketchMorph new.
	m extent: 320 @ 200.
	m show: #processes; run.
	m failure isNil and: [(Plan9 dirList: '/proc') size > 3]].
P9Sketchbook timeLimit: nil.
t value: 'a sketch with an error stops, with its message' value: [| m |
	P9Sketches compile: 'oops
	self forward: 1 / 0' classified: 'sketches'.
	m := P9SketchMorph new.
	m extent: 320 @ 200.
	m show: #oops; run.
	(m failure includesSubString: 'ZeroDivide') and: [P9Sketches removeSelector: #oops. true]].
t value: 'a sketch that never ends is stopped' value: [| m |
	P9Sketchbook timeLimit: 400.
	P9Sketches compile: 'forever
	[true] whileTrue: [self right: 1]' classified: 'sketches'.
	m := P9SketchMorph new.
	m extent: 320 @ 200.
	m show: #forever; run.
	P9Sketchbook timeLimit: nil.
	P9Sketches removeSelector: #forever.
	(m failure includesSubString: 'stopped') and: [P9Sketchbook timeLimit = 3000]].
t value: 'a click on the picture runs the sketch again from its start' value: [| m n |
	m := P9SketchMorph new.
	m extent: 320 @ 200.
	m show: #hello; run; run.
	n := m frame.
	m mouseDown: nil.
	(n = 2) and: [m frame = 0 and: [(m handlesMouseDown: nil) and: [m run. m frame = 1]]]].
log close.
!
"(a second chunk: one method holds at most 256 literals)"
| log t settle win book mid wrong |
log := (FileStream fileNamed: '/work/o/sketchbook.st.log') setToEnd; yourself.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
"Let the World run for ms milliseconds, and at least ten cycles: one slow cycle (a window's
first drawing) can take all of the time."
settle := [:ms | | end n | end := Time millisecondClockValue + ms. n := 0.
	[n < 10 or: [Time millisecondClockValue < end]] whileTrue: [World doOneCycleNow. (Delay forMilliseconds: 20) wait. n := n + 1]].
mid := [:form | form colorAt: form extent // 2].
Plan9 setUpImage.
t value: 'the window opens with the sketches, the picture and the code' value: [
	settle value: 100.	"the World has not stepped while the tests above ran: let it catch up"
	win := P9Sketchbook open.
	book := win model.
	settle value: 600.
	wrong := OrderedCollection new.
	(win isKindOf: SystemWindow) ifFalse: [wrong add: 'window ', win printString].
	(book sketchList includes: #tree) ifFalse: [wrong add: 'list ', book sketchList printString].
	book selected == #tree ifFalse: [wrong add: 'selected ', book selected printString].
	((book code asString beginsWith: 'tree') and: [(book code asString includes: Character lf) not])
		ifFalse: [wrong add: 'code ', (book code asString first: 20) printString].
	(book canvas form notNil and: [book canvas failure isNil])
		ifFalse: [wrong add: 'picture ', book canvas failure printString].
	win label = 'Sketchbook: tree' ifFalse: [wrong add: 'label ', win label].
	win imageForm width > 200 ifFalse: [wrong add: 'width'].
	wrong isEmpty or: [wrong asArray]].
t value: 'under the picture a tag line of words (the sketch''s file at its end), the list and the code' value: [| tag list code |
	tag := win paneMorphs detect: [:p | p isKindOf: P9TagMorph] ifNone: [nil].
	list := win paneMorphs detect: [:p | p isKindOf: PluggableListMorph] ifNone: [nil].
	code := win paneMorphs detect: [:p | p isKindOf: PluggableTextMorph] ifNone: [nil].
	tag notNil and: [list notNil and: [code notNil
		and: [tag height = Plan9 rowHeight and: [tag top >= book canvas bottom
		and: [list top >= tag bottom and: [code top >= tag bottom and: [list right <= code left
		and: [(tag words collect: [:p | p first]) = #('New' 'Delete' 'Save picture' 'Edit in acme' 'Words')
		and: [book status = (P9Sketchbook filePrefix, 'tree')
		and: [list hIsScrollbarShowing not
		and: [(win paneMorphs anySatisfy: [:p | p isKindOf: PluggableButtonMorph]) not]]]]]]]]]]]].
t value: 'a sketch that asks the time runs again and again' value: [| n |
	n := book canvas frame.
	settle value: 1200.
	book canvas frame > (n + 1)].
t value: 'accepting code makes and draws a sketch' value: [
	(book code: 'dotty
	self clear: Color red' asText notifying: nil) == true
		and: [settle value: 300.
			book selected == #dotty
			and: [(book sketchList includes: #dotty)
			and: [(mid value: book canvas form) = Color red
			and: [win label = 'Sketchbook: dotty']]]]].
t value: 'accepting code with a syntax error keeps the sketch' value: [
	([book code: 'dotty
	self clear: (' asText notifying: nil] on: SyntaxErrorNotification do: [:e | e return: false]) == false
		and: [settle value: 300. (mid value: book canvas form) = Color red]].
t value: 'a sketch compiled elsewhere is drawn again, and its code shown' value: [
	P9Sketches compile: 'dotty
	self clear: Color blue' classified: 'sketches'.
	settle value: 900.
	((mid value: book canvas form) = Color blue) and: [book code includesSubString: 'blue']].
t value: 'a sketch made elsewhere joins the list' value: [
	P9Sketches compile: 'aaa
	self clear: Color green' classified: 'sketches'.
	settle value: 900.
	(book sketchList includes: #aaa) and: [book selected == #dotty]].
t value: 'a sketch removed elsewhere leaves it, and another is shown' value: [
	P9Sketches removeSelector: #dotty.
	settle value: 900.
	(book sketchList includes: #dotty) not
		and: [book selected == #aaa and: [(mid value: book canvas form) = Color green]]].
t value: 'New makes a sketch that draws' value: [| name |
	name := book newSketch.
	settle value: 400.
	name == #sketch1
		and: [book selected == #sketch1
		and: [book canvas failure isNil
		and: [(book code beginsWith: 'sketch1')
		and: [book remove: #sketch1. book remove: #aaa. settle value: 400. (book sketchList includes: #sketch1) not]]]]].
t value: 'Save picture writes a Plan 9 image (on a ramfs: the test host cannot truncate)' value: [| f bytes |
	Plan9 rc: 'mkdir -p /work/o/ram3; ramfs -m /work/o/ram3 </dev/null >/dev/null >[2=1]'.
	f := Form extent: 7 @ 5 depth: 32.
	f fillColor: (Color r: 1 g: 0 b: 0).
	P9Sketchbook write: f asImageNamed: '/work/o/ram3/red.bit'.
	bytes := (P9File named: '/work/o/ram3/red.bit') bytes.
	bytes size = (60 + (7 * 5 * 4))
		and: [(bytes first: 60) asString = '   x8r8g8b8           0           0           7           5 '
		and: [(bytes at: 61) = 0 and: [(bytes at: 62) = 0 and: [(bytes at: 63) = 255
		and: [(Plan9 rc: 'file /work/o/ram3/red.bit') includesSubString: 'image']]]]]].
t value: 'Edit in acme says it needs rio' value: [
	book select: #hello.
	book editInAcme.
	book canvas note includesSubString: 'rio'].
t value: 'Words opens the turtle''s words' value: [| w |
	book words.
	settle value: 200.
	w := World submorphs detect: [:m | (m isKindOf: SystemWindow) and: [m label = 'Sketchbook words']] ifNone: [nil].
	w notNil and: [(w model contents asString includesSubString: 'label: aString') and: [w width > 400 and: [w delete. win delete. true]]]].
log close.
!
