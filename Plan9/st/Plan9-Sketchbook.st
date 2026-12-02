"Plan9-Sketchbook: drawings you change while they run (HyperPlan9). Apps > Sketchbook.

	P9Turtle       a turtle on a Form: the words a sketch draws with
	P9Sketches     the sketches: each is a method in the protocol 'sketches', and so a file,
	               /mnt/squeak/classes/P9Sketches/methods/sketches/<name> (squeakfs)
	P9SketchMorph  the picture: runs the selected sketch, again when its method changes
	P9Sketchbook   the window: the sketches, the picture and the code

Accept a sketch's code (Ctrl-S), or write its file from Plan 9 (Put in acme), and the picture
follows."!

Object subclass: #P9Turtle
	instanceVariableNames: 'form canvas port portColor lastBrush unit origin position heading penDown color pen penPixels stack time frame mouse again random measuring bounds scale shift'
	classVariableNames: 'Hues Shades Stamps Sky'
	poolDictionaries: ''
	category: 'Plan9-Sketchbook'!

P9Turtle subclass: #P9Sketches
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Sketchbook'!

Morph subclass: #P9SketchMorph
	instanceVariableNames: 'book form selector method started frame nextRun forced failure note noteUntil lastMs lastCheck mouse'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Sketchbook'!

Model subclass: #P9Sketchbook
	instanceVariableNames: 'selected known canvas'
	classVariableNames: 'TimeLimit'
	poolDictionaries: ''
	category: 'Plan9-Sketchbook'!

P9Turtle comment: 'A turtle that draws on a Form. A sketch (a method of P9Sketches) is a turtle, so it says self forward: 10.

The picture is 100 high whatever its size in pixels; 0 @ 0 is its middle, x grows to the right and y up. The turtle starts in the middle facing up, pen down. Angles are in degrees.

	forward: n   back: n     move, drawing if the pen is down
	left: a   right: a       turn (degrees)
	heading   heading: a     0 is up, 90 is to the right
	goto: aPoint             jump there without drawing
	drawTo: aPoint           draw a line to there
	home                     the middle, facing up
	position   x   y         where the turtle is
	up   down                the pen
	push   pop               remember place, heading, pen and color; go back
	pen: n                   the width of the line
	color: aColor   gray: n  n from 0 (black) to 1 (white)
	hue: a                   from the wheel: 0 red, 120 green, 240 blue
	hue: a bright: n         the same, darker (n from 0 to 1)
	dot: n   circle: n       a filled dot, or a ring, n across
	text: aString            centered on the turtle
	label: aString           just ahead of the turtle, clear of it
	clear: aColor            fill the picture
	clear: top to: bottom    fill it with a gradient
	width   height           of the picture (height is 100)
	fit: aBlock              draw what aBlock draws as large as will fit
	random: n                1 to n; the same numbers on every run
	time                     seconds since the start; asking makes it move
	mouse                    the mouse in the picture; asking makes it move
	frame                    how many times the sketch has run
	again: seconds           run the sketch again after that long'!

P9Sketches comment: 'The Sketchbook''s sketches: each method in the protocol ''sketches'' draws a picture with the turtle it inherits (see P9Turtle''s comment for the words). Each is also a file, /mnt/squeak/classes/P9Sketches/methods/sketches/<name>: writing it compiles it, and the Sketchbook draws it again.'!

!P9Turtle class methodsFor: 'colors' stamp: 'hp9 12/1/2026'!
hue: degrees
	"The color wheel, made once: a Color keeps its pixel value, and making either is slow."
	Hues ifNil: [Hues := (0 to: 359) collect: [:h | Color h: h s: 0.78 v: 0.92]].
	^ Hues at: degrees truncated \\ 360 + 1! !

!P9Turtle class methodsFor: 'colors' stamp: 'hp9 12/1/2026'!
hue: degrees bright: aNumber
	"The wheel's colors, darker: kept by hue and by brightness in 40 steps."
	| h v |
	h := degrees truncated \\ 360.
	v := ((aNumber max: 0) min: 1) * 40 + 0.5.
	v := v truncated.
	Shades ifNil: [Shades := Dictionary new].
	^ Shades at: h * 64 + v ifAbsentPut: [Color h: h s: 0.78 v: v / 40.0]! !

!P9Turtle class methodsFor: 'colors' stamp: 'hp9 12/1/2026'!
stamp: pixels
	"A dot that many pixels across, as a stencil: stamping it is one BitBlt, where filling an
	oval traces it in Smalltalk each time."
	Stamps ifNil: [Stamps := Dictionary new].
	^ Stamps at: pixels ifAbsentPut: [| f |
		f := Form extent: pixels @ pixels depth: 1.
		f getCanvas fillOval: f boundingBox color: Color black.
		f]! !

!P9Turtle class methodsFor: 'colors' stamp: 'hp9 12/1/2026'!
sky: top to: bottom extent: aPoint
	"A gradient as a Form; the last one is kept, for the animation that asks every frame."
	| f bands h |
	(Sky notNil and: [(Sky at: 1) = top and: [(Sky at: 2) = bottom and: [(Sky at: 3) = aPoint]]])
		ifTrue: [^ Sky at: 4].
	f := Form extent: aPoint depth: 32.
	bands := 64.
	h := aPoint y / bands.
	0 to: bands - 1 do: [:i |
		f getCanvas
			fillRectangle: (0 @ (i * h) floor corner: aPoint x @ ((i + 1) * h) ceiling)
			color: (bottom mixed: i / (bands - 1) with: top)].
	Sky := {top. bottom. aPoint. f}.
	^ f! !

!P9Turtle class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
on: aForm
	^ self new setForm: aForm time: 0 frame: 0 mouse: 0 @ 0! !

!P9Turtle methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setForm: aForm time: seconds frame: aNumber mouse: aPoint
	form := aForm.
	canvas := aForm getCanvas.
	port := BitBlt toForm: aForm.
	port combinationRule: Form over.
	unit := aForm height / 100.0.
	origin := aForm extent / 2.0.
	time := seconds.
	frame := aNumber.
	mouse := aPoint.
	measuring := false.
	scale := 1.
	shift := 0 @ 0.
	stack := OrderedCollection new.
	color := Color black.
	penDown := true.
	self pen: 0.5.
	self home! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
forward: distance
	| a |
	a := heading * 0.017453292519943295.
	self moveTo: (position x + (a sin * distance)) @ (position y + (a cos * distance))! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
back: distance
	self forward: distance negated! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
left: degrees
	heading := heading - degrees! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
right: degrees
	heading := heading + degrees! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
heading
	^ heading! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
heading: degrees
	heading := degrees! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
home
	position := 0.0 @ 0.0.
	heading := 0.
	lastBrush := nil! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
goto: aPoint
	position := aPoint.
	lastBrush := nil! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
drawTo: aPoint
	| wasDown |
	wasDown := penDown.
	penDown := true.
	self moveTo: aPoint.
	penDown := wasDown! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
position
	^ position! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
x
	^ position x! !

!P9Turtle methodsFor: 'moving' stamp: 'hp9 12/1/2026'!
y
	^ position y! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
up
	penDown := false! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
down
	penDown := true! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
pen: aNumber
	pen := aNumber.
	penPixels := (aNumber * unit + 0.5) truncated max: 1.
	port width: penPixels; height: penPixels.
	lastBrush := nil! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
color: aColor
	color := aColor! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
gray: aNumber
	color := Color gray: aNumber! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
hue: degrees
	color := self class hue: degrees! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
hue: degrees bright: aNumber
	color := self class hue: degrees bright: aNumber! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
push
	stack addLast: {position. heading. color. pen. penDown}! !

!P9Turtle methodsFor: 'pen' stamp: 'hp9 12/1/2026'!
pop
	| s |
	stack isEmpty ifTrue: [^ self error: 'pop without a push'].
	s := stack removeLast.
	position := s at: 1.
	heading := s at: 2.
	color := s at: 3.
	self pen: (s at: 4).
	penDown := s at: 5! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
dot: across
	| d p |
	measuring ifTrue: [^ self see: position].
	d := (across * unit + 0.5) truncated max: 1.
	p := self pixel: position.
	canvas stencil: (self class stamp: d) at: (p x - (d // 2)) @ (p y - (d // 2)) color: color! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
circle: across
	| d |
	measuring ifTrue: [^ self see: position].
	d := (across * unit + 0.5) truncated max: 2.
	canvas frameOval: (Rectangle center: (self pixel: position) extent: d @ d) width: penPixels color: color! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
text: aString
	| font p |
	measuring ifTrue: [^ self see: position].
	font := Preferences standardDefaultTextFont.
	p := self pixel: position.
	canvas
		drawString: aString
		at: p - (((font widthOfString: aString) // 2) @ (font height // 2))
		font: font
		color: color! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
label: aString
	"aString just ahead of the turtle, the way it is heading, and clear of it."
	| font w h a dx dy p reach |
	measuring ifTrue: [^ self see: position].
	font := Preferences standardDefaultTextFont.
	w := font widthOfString: aString.
	h := font height.
	a := heading degreesToRadians.
	dx := a sin.
	dy := a cos negated.
	"how far the middle of the text's box must be for the box to clear the turtle"
	reach := (dx abs * w / 2) + (dy abs * h / 2) + (unit * 1.5).
	p := self pixel: position.
	canvas
		drawString: aString
		at: (p x + (dx * reach) - (w / 2)) truncated @ (p y + (dy * reach) - (h / 2)) truncated
		font: font
		color: color! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
clear: aColor
	canvas fillRectangle: form boundingBox color: aColor! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
clear: top to: bottom
	"A gradient from the top of the picture to the bottom."
	canvas drawImage: (self class sky: top to: bottom extent: form extent) at: 0 @ 0! !

!P9Turtle methodsFor: 'drawing' stamp: 'hp9 12/1/2026'!
fit: aBlock
	"Draw what aBlock draws as large as the picture allows, in its middle. aBlock runs twice:
	once to measure, with nothing drawn, and once to draw."
	| start box |
	start := {position. heading. color. pen. penDown}.
	measuring := true.
	bounds := nil.
	[aBlock value] ensure: [measuring := false].
	box := bounds.
	position := start at: 1.
	heading := start at: 2.
	color := start at: 3.
	self pen: (start at: 4).
	penDown := start at: 5.
	box ifNil: [^ self].
	scale := ((self width - 8) / (box width max: 0.001)) min: (92 / (box height max: 0.001)).
	shift := (box origin + box corner) / 2 * scale negated.	"not center, which rounds"
	lastBrush := nil.
	[aBlock value] ensure: [scale := 1. shift := 0 @ 0. lastBrush := nil]! !

!P9Turtle methodsFor: 'picture' stamp: 'hp9 12/1/2026'!
width
	^ form width / unit! !

!P9Turtle methodsFor: 'picture' stamp: 'hp9 12/1/2026'!
height
	^ 100! !

!P9Turtle methodsFor: 'picture' stamp: 'hp9 12/1/2026'!
form
	^ form! !

!P9Turtle methodsFor: 'picture' stamp: 'hp9 12/1/2026'!
canvas
	"The Canvas itself, in pixels, for what the turtle has no word for."
	^ canvas! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
time
	"Seconds since the sketch started. A sketch that asks runs again at once: an animation."
	again := 0.
	^ time! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
frame
	^ frame! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
mouse
	"Where the mouse is in the picture (where it last was, when it has left). A sketch that asks
	runs again at once."
	again := 0.
	^ mouse! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
again: seconds
	"Run the sketch again after that long."
	again := again ifNil: [seconds] ifNotNil: [again min: seconds]! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
again
	"nil: once is enough."
	^ again! !

!P9Turtle methodsFor: 'time' stamp: 'hp9 12/1/2026'!
random: n
	"1 to n. The numbers are the same on every run, so a picture made with them keeps still."
	random ifNil: [random := Random seed: 9].
	^ (random next * n) truncated + 1! !

!P9Turtle methodsFor: 'private' stamp: 'hp9 12/1/2026'!
moveTo: aPoint
	"The line goes straight to a BitBlt: the brush is a square penPixels across, and where it
	was is kept, so a line that goes on from the last one is one sum, not two. (A Canvas
	would work the color and both ends out again for every line.)"
	| brush |
	penDown ifFalse: [
		position := aPoint.
		lastBrush := nil.
		^ self].
	measuring ifTrue: [
		self see: position; see: aPoint.
		position := aPoint.
		^ self].
	lastBrush ifNil: [lastBrush := self brush: position].
	brush := self brush: aPoint.
	color == portColor ifFalse: [
		port fillColor: color.
		portColor := color].
	port drawFrom: lastBrush to: brush.
	position := aPoint.
	lastBrush := brush! !

!P9Turtle methodsFor: 'private' stamp: 'hp9 12/1/2026'!
brush: aPoint
	"The brush's corner when its middle is at aPoint."
	| half |
	half := penPixels // 2.
	^ ((origin x + (aPoint x * scale + shift x * unit) + 0.5) truncated - half)
		@ ((origin y - (aPoint y * scale + shift y * unit) + 0.5) truncated - half)! !

!P9Turtle methodsFor: 'private' stamp: 'hp9 12/1/2026'!
pixel: aPoint
	"(truncated, not rounded: Float>>rounded goes by way of a Fraction)"
	^ (origin x + (aPoint x * scale + shift x * unit) + 0.5) truncated
		@ (origin y - (aPoint y * scale + shift y * unit) + 0.5) truncated! !

!P9Turtle methodsFor: 'private' stamp: 'hp9 12/1/2026'!
see: aPoint
	bounds := bounds
		ifNil: [aPoint corner: aPoint]
		ifNotNil: [bounds encompass: aPoint]! !


!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
hello
	"A sketch is a method, and you are a turtle. Change a number and accept (Ctrl-S):
	the picture follows. The picture is 100 high, and 0 @ 0 is its middle.
	Words shows what a turtle can do; New makes a sketch of your own.
	A click on the picture runs its sketch again from the start."
	self clear: (Color r: 0.99 g: 0.98 b: 0.95).
	self pen: 0.6.
	1 to: 36 do: [:i |
		self hue: i * 10.
		4 timesRepeat: [self forward: 32; right: 90].
		self right: 10]! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
tree
	"A tree in the wind. Move the mouse across it: the wind follows.
	Try other angles, or 9 levels."
	| wind branch |
	wind := self mouse x / 7 + ((self time * 1.4) sin * 3).
	self clear: (Color r: 0.78 g: 0.9 b: 1) to: (Color r: 1 g: 0.96 b: 0.85).
	self goto: 0 @ -50.
	branch := nil.
	branch := [:length :level |
		self pen: level * level * 0.04 + 0.2.
		self hue: 28 bright: 0.62 - (level * 0.045).
		self forward: length.
		level > 1
			ifTrue: [
				self push; left: 27 - wind.
				branch value: length * 0.74 value: level - 1.
				self pop; right: 21 + wind.
				branch value: length * 0.7 value: level - 1]
			ifFalse: [self hue: 80 + (self random: 50) bright: 0.8; dot: 1.8]].
	branch value: 27 value: 8! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
sunflower
	"Seeds 137.5 degrees apart, the golden angle. Try 137 or 138."
	| t |
	t := self time.
	self clear: (Color r: 0.08 g: 0.08 b: 0.14).
	1 to: 320 do: [:i |
		self home; up.
		self right: i * 137.5 + (t * 6).
		self forward: (i * 6.8) sqrt.
		self hue: i * 0.5 + (t * 25).
		self dot: i / 160 + 1]! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
dragon
	"A strip of paper folded in half nine times, opening and closing: at 90 degrees it is the
	dragon curve. fit: draws its block as large as the picture allows."
	| fold |
	fold := 50 - ((self time / 2.5) cos * 50) min: 90.
	self clear: (Color r: 0.07 g: 0.07 b: 0.12).
	self pen: 0.5.
	self fit: [
		1 to: 511 do: [:i |
			self hue: i * 0.7.
			self forward: 1.
			(i bitAnd: (i bitAnd: i negated) * 2) = 0
				ifTrue: [self left: fold]
				ifFalse: [self right: fold]]]! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
snowflake
	"Koch's snowflake, a level deeper each time (frame counts the runs)."
	| level side |
	level := self frame \\ 5.
	self again: 1.5.
	self clear: (Color r: 0.05 g: 0.12 b: 0.28).
	self color: Color white; pen: 0.4.
	side := nil.
	side := [:length :n |
		n = 0
			ifTrue: [self forward: length]
			ifFalse: [
				side value: length / 3 value: n - 1.
				self left: 60.
				side value: length / 3 value: n - 1.
				self right: 120.
				side value: length / 3 value: n - 1.
				self left: 60.
				side value: length / 3 value: n - 1]].
	self goto: -38 @ 22; heading: 90.
	3 timesRepeat: [side value: 76 value: level. self right: 120]! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
rose
	"r = cos(k a). k drifts with the time, so petals come and go."
	| k |
	k := (self time / 6) sin * 2.5 + 4.5.
	self clear: (Color r: 0.09 g: 0.06 b: 0.12).
	self pen: 0.5.
	0 to: 1800 by: 3 do: [:a | | r p |
		r := (a * k) degreesToRadians cos * 46.
		p := (a degreesToRadians cos * r) @ (a degreesToRadians sin * r).
		self hue: a / 5 + (self time * 30).
		a = 0 ifTrue: [self goto: p] ifFalse: [self drawTo: p]]! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
clock
	"The time, once a second."
	| now |
	now := Time now.
	self again: 1.
	self clear: (Color r: 0.98 g: 0.97 b: 0.93).
	1 to: 60 do: [:i |
		self home; up; right: i * 6; forward: 43; down.
		i \\ 5 = 0
			ifTrue: [self pen: 0.9; gray: 0.2; forward: 4]
			ifFalse: [self pen: 0.3; gray: 0.6; forward: 2]].
	self gray: 0.25.
	1 to: 12 do: [:h | self home; up; right: h * 30; forward: 36; text: h printString].
	self home; down; pen: 1.8; gray: 0.15.
	self right: now hour \\ 12 * 30 + (now minute / 2); forward: 22.
	self home; pen: 1.1; right: now minute * 6 + (now second / 10); forward: 32.
	self home; pen: 0.4; hue: 0; right: now second * 6; back: 6; forward: 44.
	self home; dot: 2.5! !

!P9Sketches methodsFor: 'sketches' stamp: 'hp9 12/1/2026'!
processes
	"Plan 9 through a turtle: a petal for each process in /proc, longer for more memory
	(the kilobytes in /proc/n/status), red when it is running. Every two seconds."
	| procs |
	self again: 2.
	procs := OrderedCollection new.
	(Plan9 dirList: '/proc') do: [:d | | words |
		words := [(P9File named: '/proc/', d name, '/status') contents substrings]
			on: Error do: [:e | #()].
		words size > 5 ifTrue: [procs add: words]].
	self clear: (Color r: 0.97 g: 0.98 b: 0.94).
	procs doWithIndex: [:words :i | | kb |
		kb := (words at: words size - 2) asNumber.
		self home; right: i * 360 / procs size; down.
		self pen: 1.1; hue: ((words at: 3) = 'Running' ifTrue: [0] ifFalse: [i * 9 + 90]).
		self forward: (kb + 3) ln * 3.6 + 4; dot: 2.4.
		kb > 3000 ifTrue: [self gray: 0.3; label: words first]].
	self home; gray: 0.2; dot: 3.
	self up; goto: 0 @ -46; text: procs size printString, ' processes on ', Plan9 sysname! !


!P9SketchMorph methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
initialize
	super initialize.
	self color: P9Theme current winbg.
	frame := 0.
	lastMs := 0.
	lastCheck := 0.
	forced := false! !

!P9SketchMorph methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
book: aSketchbook
	book := aSketchbook! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
form
	^ form! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
selector
	^ selector! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
failure
	"What stopped the sketch's last run, or nil."
	^ failure! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
frame
	^ frame! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
lastMs
	"How long the last run took."
	^ lastMs! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
note
	^ note! !

!P9SketchMorph methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
note: aString
	"Show aString under the picture for a few seconds."
	note := aString.
	noteUntil := Time millisecondClockValue + 6000.
	self changed! !

!P9SketchMorph methodsFor: 'running' stamp: 'hp9 12/1/2026'!
show: aSelector
	"Draw the sketch aSelector (nil: none) from its start."
	selector := aSelector.
	self restart! !

!P9SketchMorph methodsFor: 'running' stamp: 'hp9 12/2/2026'!
restart
	method := selector ifNotNil: [P9Sketches compiledMethodAt: selector ifAbsent: [nil]].
	started := Time millisecondClockValue.
	frame := 0.
	failure := nil.
	forced := true.
	nextRun := started.
	self world ifNotNil: [self startStepping]! !

!P9SketchMorph methodsFor: 'running' stamp: 'hp9 12/1/2026'!
run
	"Run the sketch once on the form. An error, or a run longer than the time limit, stops it
	(the message is drawn under the picture) until its method changes."
	| sketch t0 |
	(self width < 8 or: [self height < 8]) ifTrue: [^ self].
	(form isNil or: [form extent ~= self extent])
		ifTrue: [form := Form extent: self extent depth: 32].
	forced := false.
	failure := nil.
	method ifNil: [
		form fillColor: P9Theme current winbg.
		nextRun := nil.
		^ self changed].
	t0 := Time millisecondClockValue.
	sketch := P9Sketches new
		setForm: form
		time: (t0 - started) / 1000.0
		frame: frame
		mouse: self mouseInPicture.
	[[sketch perform: selector]
		valueWithin: (Duration milliSeconds: P9Sketchbook timeLimit)
		onTimeout: [failure := 'stopped: it ran for more than ', (P9Sketchbook timeLimit / 1000.0) printString, ' seconds (click the picture to run it again)']]
			on: Error
			do: [:e | failure := e description].
	lastMs := Time millisecondClockValue - t0.
	frame := frame + 1.
	nextRun := (failure isNil and: [sketch again notNil])
		ifTrue: [Time millisecondClockValue + ((sketch again * 1000) rounded max: (lastMs max: 40))]
		ifFalse: [nil].
	self changed! !

!P9SketchMorph methodsFor: 'running' stamp: 'hp9 12/1/2026'!
mouseInPicture
	"The hand in the turtle's coordinates; where it last was once it has left the picture."
	| p u |
	p := [self activeHand position] on: Error do: [:e | nil].
	(p notNil and: [self bounds containsPoint: p]) ifFalse: [^ mouse ifNil: [0 @ 0]].
	u := self height / 100.0.
	^ mouse := ((p x - self center x) / u) @ ((self center y - p y) / u)! !

!P9SketchMorph methodsFor: 'running' stamp: 'hp9 12/1/2026'!
isLive
	"An animation runs while its window is the front one, and open."
	| w |
	w := self ownerThatIsA: SystemWindow.
	w ifNil: [^ true].
	^ w isCollapsed not and: [w == SystemWindow topWindow]! !

!P9SketchMorph methodsFor: 'events' stamp: 'hp9 12/1/2026'!
handlesMouseDown: anEvent
	^ true! !

!P9SketchMorph methodsFor: 'events' stamp: 'hp9 12/1/2026'!
mouseDown: anEvent
	"A click runs the sketch again from its start: an animation from time 0, and a sketch that
	was stopped gets another try."
	self restart! !

!P9SketchMorph methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
wantsSteps
	^ true! !

!P9SketchMorph methodsFor: 'stepping' stamp: 'hp9 12/2/2026'!
stepTime
	^ (forced or: [nextRun notNil or: [noteUntil notNil]]) ifTrue: [40] ifFalse: [300]! !

!P9SketchMorph methodsFor: 'stepping' stamp: 'hp9 12/1/2026'!
step
	| now |
	now := Time millisecondClockValue.
	(now - lastCheck) abs > 300 ifTrue: [
		lastCheck := now.
		book ifNotNil: [book checkForChanges].
		(selector notNil and: [(P9Sketches compiledMethodAt: selector ifAbsent: [nil]) ~~ method])
			ifTrue: [
				self restart.
				book ifNotNil: [book sourceChanged]]].
	(noteUntil notNil and: [now > noteUntil]) ifTrue: [
		note := nil.
		noteUntil := nil.
		self changed].
	(form notNil and: [form extent ~= self extent]) ifTrue: [
		forced := true.
		nextRun ifNil: [nextRun := now]].
	(nextRun notNil and: [now >= nextRun and: [forced or: [self isLive]]]) ifTrue: [self run]! !

!P9SketchMorph methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
drawOn: aCanvas
	"The picture is the sketch's own. What is said under it (a note, or why the sketch
	stopped) is a line of the theme's bar: a failure in red toned to it."
	| t message |
	t := P9Theme current.
	form
		ifNil: [aCanvas fillRectangle: self bounds color: t winbg]
		ifNotNil: [aCanvas clipBy: self bounds during: [:c | c drawImage: form at: self position]].
	message := failure ifNil: [note].
	message ifNotNil: [| font box |
		font := Preferences standardDefaultTextFont.
		box := self bounds left @ (self bounds bottom - font height - 8) corner: self bounds bottomRight.
		aCanvas fillRectangle: box color: t barbg.
		aCanvas fillRectangle: (box topLeft extent: box width @ 1) color: t barbord.
		aCanvas clipBy: box during: [:c |
			c
				drawString: message
				at: box origin + (8 @ 5)
				font: font
				color: (failure ifNil: [t bartext] ifNotNil: [(t tone: (Color r: 0.75 g: 0 b: 0)) mixed: 0.85 with: t bartext])]].
	P9Desk framePane: self on: aCanvas! !

!P9SketchMorph methodsFor: 'drawing' stamp: 'hp9 12/2/2026'!
themeChanged
	"P9Desk: the theme has changed."
	self color: P9Theme current winbg.
	method ifNil: [form := nil].
	self changed! !


!P9Sketchbook class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
open
	^ self openOn: #tree! !

!P9Sketchbook class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
openOn: aSelector
	"Open a Sketchbook showing the sketch aSelector. Answer its window: the picture, under it
	a tag line of words to click, under that the sketches and the code of the one that shows.
	(The list of sketches has no bar across its bottom: there is no room for one when the
	window is small, and the names are short.)"
	| book win |
	book := self new.
	win := ToolBuilder build: book.
	win paneMorphs do: [:p | (p isKindOf: PluggableListMorph) ifTrue: [p hideHScrollBarIndefinitely: true]].
	win addMorph: book canvas frame: (0 @ 0 corner: 1 @ self split).
	win
		addMorph: (P9TagMorph on: book words: #tagWords status: #status)
		fullFrame: (Plan9 rowAt: self split).
	book select: ((book selectors includes: aSelector)
		ifTrue: [aSelector]
		ifFalse: [book selectors isEmpty ifFalse: [book selectors first]]).
	^ ToolBuilder default open: win! !

!P9Sketchbook class methodsFor: 'opening' stamp: 'hp9 12/2/2026'!
split
	"How much of the window's height is the picture's."
	^ 0.55! !

!P9Sketchbook class methodsFor: 'opening' stamp: 'hp9 12/1/2026'!
openAtCorner
	"Open in the bottom right corner of the screen, leaving the top and the left of it free:
	in front of the welcome, as Squeak starts."
	| win |
	win := self open.
	win extent: (win extent min: (World extent * (0.78 @ 0.8)) rounded).
	win position: World bottomRight - win extent - (4 @ 4).
	^ win! !

!P9Sketchbook class methodsFor: 'settings' stamp: 'hp9 12/1/2026'!
timeLimit
	"Milliseconds a sketch may run before it is stopped."
	^ TimeLimit ifNil: [3000]! !

!P9Sketchbook class methodsFor: 'settings' stamp: 'hp9 12/1/2026'!
timeLimit: milliseconds
	TimeLimit := milliseconds! !

!P9Sketchbook class methodsFor: 'settings' stamp: 'hp9 12/1/2026'!
filePrefix
	"Where squeakfs has the sketches, once it is mounted on /mnt/squeak."
	^ '/mnt/squeak/classes/P9Sketches/methods/sketches/'! !

!P9Sketchbook class methodsFor: 'settings' stamp: 'hp9 12/1/2026'!
template
	^ 'NAME
	"A sketch of your own: draw here, and accept. To name it, change the first line."
	self clear: Color white.
	self pen: 1.
	1 to: 5 do: [:i |
		self hue: i * 72.
		self forward: 60; right: 144]'! !

!P9Sketchbook class methodsFor: 'pictures' stamp: 'hp9 12/1/2026'!
write: aForm asImageNamed: aPath
	"Write aForm as a Plan 9 image file (image(6): five decimal fields, then the pixels, here
	x8r8g8b8), which page(1) shows and other Plan 9 programs read."
	| f header stream |
	f := aForm depth = 32 ifTrue: [aForm] ifFalse: [aForm asFormOfDepth: 32].
	header := WriteStream on: String new.
	{'x8r8g8b8'. 0. 0. f width. f height} do: [:x |
		header nextPutAll: (x asString padded: #left to: 11 with: $ ); space].
	stream := FileStream forceNewFileNamed: aPath.
	[stream binary.
	 stream nextPutAll: header contents asByteArray.
	 stream nextPutAll: f bits] ensure: [stream close]! !

!P9Sketchbook methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
initialize
	super initialize.
	canvas := P9SketchMorph new book: self; yourself.
	known := self selectors! !

!P9Sketchbook methodsFor: 'building' stamp: 'hp9 12/2/2026'!
buildWith: builder
	"The picture and the tag line go in above these (openOn:): a builder has no spec for a
	morph of one's own."
	| win kids y |
	y := self class split.
	win := builder pluggableWindowSpec new.
	win model: self; label: 'Sketchbook'; extent: (Plan9 scaled: 760 @ 540).
	kids := OrderedCollection new.
	kids add: (builder pluggableListSpec new
		model: self; list: #sketchList; getIndex: #sketchIndex; setIndex: #sketchIndex:;
		frame: (Plan9 underRowAt: y from: 0 to: 0.2); yourself).
	kids add: (builder pluggableCodePaneSpec new
		model: self; getText: #code; setText: #code:notifying:;
		frame: (Plan9 underRowAt: y from: 0.2 to: 1); yourself).
	win children: kids.
	^ builder build: win! !

!P9Sketchbook methodsFor: 'building' stamp: 'hp9 12/2/2026'!
tagWords
	"The words of the tag line, and what each sends."
	^ #(#('New' #newSketch) #('Delete' #removeSketch) #('Save picture' #savePicture) #('Edit in acme' #editInAcme) #('Words' #words))! !

!P9Sketchbook methodsFor: 'building' stamp: 'hp9 12/2/2026'!
status
	"At the right of the tag line: where the sketch is as a file."
	^ selected ifNotNil: [self class filePrefix, selected]! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
canvas
	^ canvas! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
selected
	^ selected! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
selectors
	"The sketches: the methods in P9Sketches' protocol 'sketches', by name."
	^ (P9Sketches organization listAtCategoryNamed: 'sketches') asSortedCollection asArray! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
sketchList
	^ known := self selectors! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
sketchIndex
	^ known indexOf: selected! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
sketchIndex: anInteger
	self select: (anInteger = 0 ifFalse: [known at: anInteger])! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
select: aSelector
	selected := aSelector.
	canvas show: selected.
	self changed: #sketchIndex.
	self changed: #code.
	self relabel! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
code
	selected ifNil: [^ ''].
	^ Plan9 toSqueakLines: (P9Sketches sourceCodeAt: selected ifAbsent: ['']) asString! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
code: aText notifying: aController
	"Accept: compile the sketch (a syntax error goes into the text, where it is) and draw it.
	A new first line makes a new sketch."
	| sel |
	Plan9 setUpImage.
	sel := P9Sketches compile: aText asString classified: 'sketches' notifying: aController.
	sel ifNil: [^ false].
	selected := sel.
	canvas show: selected.
	self changed: #sketchList.
	self changed: #sketchIndex.
	self relabel.
	^ true! !

!P9Sketchbook methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
aboutToStyle: aStyler
	"The code pane colors the sketch as a method of P9Sketches."
	aStyler classOrMetaClass: P9Sketches.
	^ true! !

!P9Sketchbook methodsFor: 'changes' stamp: 'hp9 12/1/2026'!
checkForChanges
	"The picture asks a few times a second: sketches come and go from outside too (squeakfs:
	a file made or removed in /mnt/squeak/classes/P9Sketches/methods/sketches)."
	| now |
	now := self selectors.
	now = known ifTrue: [^ self].
	known := now.
	self changed: #sketchList.
	(now includes: selected)
		ifTrue: [self changed: #sketchIndex]
		ifFalse: [self select: (now isEmpty ifFalse: [now first])]! !

!P9Sketchbook methodsFor: 'changes' stamp: 'hp9 12/1/2026'!
sourceChanged
	"The selected sketch was compiled somewhere else: show the new code, unless there are
	edits here that it would throw away."
	(self dependents anySatisfy: [:d |
		(d isKindOf: PluggableTextMorph) and: [d getTextSelector == #code and: [d hasUnacceptedEdits]]])
			ifFalse: [self changed: #code]! !

!P9Sketchbook methodsFor: 'changes' stamp: 'hp9 12/1/2026'!
relabel
	(canvas ownerThatIsA: SystemWindow) ifNotNil: [:w |
		w setLabel: (selected ifNil: ['Sketchbook'] ifNotNil: ['Sketchbook: ', selected])]! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
newSketch
	"Make a sketch with a name not yet taken, and show it."
	| name n |
	n := 1.
	[name := ('sketch', n printString) asSymbol.
	 P9Sketches includesSelector: name] whileTrue: [n := n + 1].
	Plan9 setUpImage.
	P9Sketches
		compile: (Plan9 toSqueakLines: (self class template copyReplaceAll: 'NAME' with: name))
		classified: 'sketches'.
	self checkForChanges.
	self select: name.
	^ name! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
removeSketch
	selected ifNil: [^ self].
	(self confirm: 'Delete the sketch ', selected, '?') ifFalse: [^ self].
	self remove: selected! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
remove: aSelector
	P9Sketches removeSelector: aSelector.
	self checkForChanges! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
savePicture
	"Write the picture to /tmp as a Plan 9 image."
	| path |
	(selected isNil or: [canvas form isNil]) ifTrue: [^ self].
	path := '/tmp/', selected, '.bit'.
	[self class write: canvas form asImageNamed: path.
	 canvas note: 'Saved ', path, ', a Plan 9 image: page ', path]
		on: Error
		do: [:e | canvas note: 'Not saved: ', e description]! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/2/2026'!
editInAcme
	"Plumb the sketch's file into the existing running acme (standard Plan 9 behaviour), or
	open a new acme window only if plumber is not running. Put in acme compiles the sketch."
	| file data msg st acmeWin |
	selected ifNil: [^ self].
	(P9File named: '/dev/winid') exists
		ifFalse: [^ canvas note: 'acme needs rio: start Squeak from a rio window (run_squeak).'].
	file := self class filePrefix, selected.
	(P9File named: '/mnt/plumb/send') exists ifTrue: [
		data := Plan9 toUtf8: file.
		msg := 'squeak', String lf, 'edit', String lf, '/', String lf,
			'text', String lf, 'action=showfile', String lf,
			data size printString, String lf, file.
		[(P9File named: '/mnt/plumb/send') ctl: msg.
		 st := P9Wm default stateText.
		 st ifNotNil: [
			acmeWin := (P9WmState parse: st) windows
				detect: [:w | (w at: #title ifAbsent: ['']) = 'acme']
				ifNone: [nil].
			acmeWin ifNotNil: [P9Wm default ctl: 'focus win ', (acmeWin at: #id) printString]].
		 canvas note: 'Plumbed to acme: change the sketch, then Put.']
			on: Error
			do: [:e | canvas note: 'Plumb failed: ', e description].
		^ self].
	[(P9File named: '/dev/wctl') ctl: 'new -dx 900 -dy 640 squeakfs && acme ', file.
	 canvas note: 'In acme: change the sketch, then Put.']
		on: Error
		do: [:e | canvas note: 'No acme: ', e description]! !

!P9Sketchbook methodsFor: 'actions' stamp: 'hp9 12/1/2026'!
words
	"The turtle's words, in a workspace wide enough for them."
	| w win |
	w := Workspace new.
	w contents: (Plan9 toSqueakLines: P9Turtle comment asString, '

Each sketch is also a file. In an rc window (run_squeak mounts /mnt/squeak there):
	cd ', (self class filePrefix allButLast), '
	ls
	acme tree                        (change it, Put: the picture follows)
	sed 1s/hello/mine/ hello >mine   (a new sketch: a method is named by its first line)
	rm mine').
	w openLabel: 'Sketchbook words'.
	win := World submorphs detect: [:m | (m isKindOf: SystemWindow) and: [m model == w]] ifNone: [nil].
	win ifNotNil: [
		win extent: ((Plan9 scaled: 560 @ 440) min: World extent - (20 @ 60)).
		win position: World topLeft + (10 @ 40)].
	^ win! !

"Register the Sketchbook in the Apps menu (and World > open...)."
TheWorldMenu registerOpenCommand: {'Sketchbook'. {P9Sketchbook. #open}. 'Drawings you change while they run; each is a method, and a file'}!
