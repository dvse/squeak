"The VM itself, headless: its internal plugins (without them the image falls back to Smalltalk,
some hundred times slower, and nothing says so) answer what the Smalltalk code answers, and
its timer wakes a Delay on time."
| log t |
log := FileStream forceNewFileNamed: '/work/o/vm.st.log'.
t := [:name :blk | | r |
	r := [blk value] on: Error do: [:e | 'ERROR ', e class name, ': ', e messageText asString].
	log nextPutAll: ((r == true) ifTrue: ['PASS '] ifFalse: ['FAIL ']), name.
	(r == true) ifFalse: [log nextPutAll: ' -> ', r printString].
	log nextPut: Character lf; flush].
t value: 'the internal plugins are built in' value: [| have missing |
	have := Smalltalk listBuiltinModules collect: [:m | m copyUpTo: $ ].
	missing := #('BitBltPlugin' 'B2DPlugin' 'FilePlugin' 'SocketPlugin' 'Plan9Plugin' 'MiscPrimitivePlugin' 'LargeIntegers'
		'ZipPlugin' 'FloatArrayPlugin' 'Matrix2x3Plugin' 'BMPReadWriterPlugin' 'DSAPrims' 'JPEGReaderPlugin')
			reject: [:m | have includes: m].
	missing isEmpty or: [missing]].
t value: 'strings: the primitives are used, not the Smalltalk beside them' value: [| a b ms |
	a := 'the quick brown fox jumps over the lazy dog'. b := 'the quick brown fox jumps over the lazy cat'.
	ms := Time millisecondsToRun: [20000 timesRepeat: [a < b. a hash. a indexOf: $z]].
	"(in Smalltalk this takes about 9 seconds here; with the primitives, about half a second)"
	ms < 3000 or: [ms]].
t value: 'strings: compare, search, translate' value: [
	('abc' < 'abd') and: [('abd' < 'abc') not and: [('abc' = 'abc') and: [('abc' = 'abd') not
		and: [('Abc' sameAs: 'aBC') and: [('abc' compare: 'abd') = 1 and: [('abd' compare: 'abc') = 3 and: [('abc' compare: 'abc') = 2
		and: [('hello world' findString: 'world') = 7 and: [('hello world' findString: 'word') = 0
		and: [('hello' indexOf: $l) = 3 and: [('hello' indexOf: $z) = 0
		and: [('Hello, World' asUppercase = 'HELLO, WORLD') and: ['Hello, World' asLowercase = 'hello, world']]]]]]]]]]]]]].
t value: 'strings: hash is the hash the image''s own code computes' value: [| h |
	h := [:s | | hash low |
		hash := 0.
		s do: [:c |
			hash := hash + c asciiValue.
			low := hash bitAnd: 16383.
			hash := (16r260D * low + ((16r260D * (hash bitShift: -14) + (16r0065 * low) bitAnd: 16383) * 16384)) bitAnd: 16r0FFFFFFF].
		hash].
	#('' 'a' 'hello' 'the quick brown fox jumps over the lazy dog') allSatisfy: [:s |
		(ByteString stringHash: s initialHash: 0) = (h value: s)]].
t value: 'large integers: arithmetic' value: [| a b |
	a := 2 raisedTo: 100. b := 30 factorial.
	(a printString = '1267650600228229401496703205376')
		and: [b = 265252859812191058636308480000000
		and: [(b // 29 factorial) = 30
		and: [(b \\ 1000007) = (((1 to: 30) inject: 1 into: [:x :i | x * i \\ 1000007]))
		and: [(a - a + 5) = 5
		and: [(a * a) = (2 raisedTo: 200)
		and: [((0 - a) * a) = (0 - (2 raisedTo: 200))
		and: [((0 - a) + a) = 0
		and: [(a + 1 - a) = 1
		and: [(a // (0 - 3)) * (0 - 3) + (a \\ (0 - 3)) = a
		and: [(a gcd: b) = (2 raisedTo: 26)
		and: [(1000 factorial printString size) = 2568]]]]]]]]]]]].
t value: 'large integers: bits and comparing' value: [| a |
	a := 2 raisedTo: 70.
	((a bitOr: 1) - a) = 1
		and: [(a bitShift: -69) = 2
		and: [(a bitShift: 30) = (2 raisedTo: 100)
		and: [((a + 255) bitAnd: 255) = 255
		and: [((a + 5) bitXor: a) = 5
		and: [(a < (a + 1)) and: [(a > (a + 1)) not and: [((0 - a) < a) and: [(a = (2 raisedTo: 70)) and: [(a = (a + 1)) not
		and: [(a highBit = 71) and: [(16rFFFFFFFF + 1) = 4294967296 and: [(1073741823 + 1) = 1073741824 and: [(1073741823 * 1073741823) = 1152921502459363329]]]]]]]]]]]]]].
t value: 'compression: gzip and back' value: [| s |
	s := String new: 50000 withAll: $a.
	1 to: s size by: 7 do: [:i | s at: i put: (Character value: 65 + (i \\ 23))].
	(s zipped size < 5000) and: [s zipped unzipped = s and: ['' zipped unzipped = '']]].
t value: 'compression: a PNG written and read is the same picture' value: [| f bytes g |
	f := Form extent: 120 @ 80 depth: 32.
	f fillColor: (Color r: 0.2 g: 0.4 b: 0.8).
	f getCanvas fillRectangle: (10 @ 10 corner: 60 @ 50) color: Color red.
	bytes := ByteArray streamContents: [:s | PNGReadWriter putForm: f onStream: s].
	g := PNGReadWriter formFromStream: (ReadStream on: bytes).
	(bytes size between: 100 and: 3000)
		and: [g extent = f extent
		and: [(g colorAt: 20 @ 20) = Color red
		and: [((g pixelValueAt: 100 @ 70) bitAnd: 16rFFFFFF) = ((f pixelValueAt: 100 @ 70) bitAnd: 16rFFFFFF)]]]].
t value: 'compression: a Bitmap' value: [| b |
	b := Bitmap new: 5000 withAll: 7.
	1 to: 5000 by: 13 do: [:i | b at: i put: i * 1000003 \\ 16r7FFFFFFF].
	(Bitmap decompressFromByteArray: b compressToByteArray) = b].
t value: 'float arrays and transforms' value: [| a m |
	a := FloatArray with: 1.5 with: 2.5 with: -4.0.
	m := MatrixTransform2x3 withOffset: 3 @ 4.
	((a * 2.0) = (FloatArray with: 3.0 with: 5.0 with: -8.0))
		and: [(a + a) = (a * 2.0)
		and: [a sum = 0.0
		and: [(a dot: a) = 24.5
		and: [(m localPointToGlobal: 1 @ 1) = (4 @ 5)
		and: [((MatrixTransform2x3 withScale: 2 @ 3) localPointToGlobal: 5 @ 7) = (10 @ 21)]]]]]].
t value: 'SHA-1' value: [
	(SecureHashAlgorithm new hashMessage: 'abc') = 16rA9993E364706816ABA3E25717850C26C9CD0D89D].
t value: 'a BMP written and read is the same picture' value: [| f g name |
	f := Form extent: 33 @ 21 depth: 32.
	f fillColor: (Color r: 0 g: 1 b: 0).
	f getCanvas fillRectangle: (5 @ 5 corner: 20 @ 15) color: Color blue.
	name := '/work/o/vm-', Time millisecondClockValue printString, '.bmp'.
	f writeBMPfileNamed: name.
	g := Form fromFileNamed: name.
	g extent = f extent
		and: [((g pixelValueAt: 10 @ 10) bitAnd: 16rFFFFFF) = 16r0000FF
		and: [((g pixelValueAt: 30 @ 18) bitAnd: 16rFFFFFF) = 16r00FF00]]].
t value: 'a Delay of 20 ms takes 20 ms, not 40 (the idle process must not sleep past it)' value: [| ms |
	5 timesRepeat: [(Delay forMilliseconds: 20) wait].
	ms := (Time millisecondsToRun: [25 timesRepeat: [(Delay forMilliseconds: 20) wait]]) / 25.0.
	(ms between: 19 and: 30) or: [ms]].
t value: 'Morphic runs more than 35 cycles a second when idle' value: [| n t0 |
	n := 0. t0 := Time millisecondClockValue.
	[Time millisecondClockValue - t0 < 2000] whileTrue: [World doOneCycle. n := n + 1].
	n > 70 or: [n / 2.0]].
t value: 'the VM''s options are kept for the image to read (here: -headless)' value: [
	(((1 to: 8) collect: [:i | Smalltalk getSystemAttribute: i negated]) includes: '-headless') and: [Plan9 headless]].
log close.
!
