"Plan9-Squeakfs: the image served as a 9P2000 file tree (HyperPlan9). P9Squeakfs start posts
/srv/squeak.$user; mount it with squeakfs(1) (rc: squeakfs; it mounts on /mnt/squeak):

	/mnt/squeak/ctl            read: image, version, memory; write: save, gc, quit
	/mnt/squeak/transcript     the Transcript; reads return its text, then wait for more (follow)
	/mnt/squeak/eval/clone     read: a new evaluation n
	/mnt/squeak/eval/n/data    write an expression (evaluated at once; a syntax or runtime error
	                           is the write's error), read its printString
	/mnt/squeak/eval/n/ctl     write close
	/mnt/squeak/classes/C/{definition,comment,category}
	/mnt/squeak/classes/C/methods/protocol/selector    the source; write to compile (at close);
	                           create a file to add a method; remove to remove it
	/mnt/squeak/classes/C/class/...                    the metaclass, the same way
	/mnt/squeak/categories/category/C                  the classes of each system category
	/mnt/squeak/windows/n/{label,bounds,text,ctl}      ctl: close, collapse, expand, front
	/mnt/squeak/processes/n/{name,priority,state,ctl}  ctl: suspend, resume, terminate

Text is UTF-8 with Plan 9 newlines. A / in a protocol or selector name (the selector //) is
shown as U+2215. The server is Smalltalk (P9Server) on a pipe the VM posts in /srv, read by
the VM's async reader (Plan9Plugin), so Plan 9 sees an ordinary file server."!

Object subclass: #P9Buf
	instanceVariableNames: 'bytes pos'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Msg
	instanceVariableNames: 'type tag fid newfid msize version uname aname wnames mode perm name offset count data stat oldtag'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Out
	instanceVariableNames: 'stream'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Fid
	instanceVariableNames: 'node isOpen mode snapshot buffer dirty state'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Node
	instanceVariableNames: 'name parent'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

P9Node subclass: #P9DirNode
	instanceVariableNames: 'childrenBlock lookupBlock createBlock'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

P9Node subclass: #P9TextNode
	instanceVariableNames: 'getBlock setBlock removeBlock'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

P9Node subclass: #P9CtlNode
	instanceVariableNames: 'getBlock commandBlock'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

P9Node subclass: #P9LogNode
	instanceVariableNames: 'log'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

P9Node subclass: #P9EvalDataNode
	instanceVariableNames: 'session'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Log
	instanceVariableNames: 'text base limit'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9EvalSession
	instanceVariableNames: 'number result'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Server
	instanceVariableNames: 'root fids msize fd srvFd srvName reader process pending qids buffer running'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

Object subclass: #P9Squeakfs
	instanceVariableNames: ''
	classVariableNames: 'Evals NextEval Server TranscriptLog WindowIds'
	poolDictionaries: ''
	category: 'Plan9-Squeakfs'!

!P9Buf class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
on: aByteArray
	^ self new setBytes: aByteArray! !

!P9Buf methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setBytes: aByteArray
	bytes := aByteArray.
	pos := 1! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
u8
	pos := pos + 1.
	^ bytes at: pos - 1! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
u16
	^ self u8 + (self u8 bitShift: 8)! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
u32
	^ self u16 + (self u16 bitShift: 16)! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
u64
	^ self u32 + (self u32 bitShift: 32)! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
bytes: n
	pos := pos + n.
	^ bytes copyFrom: pos - n to: pos - 1! !

!P9Buf methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
string
	^ Plan9 fromUtf8: (self bytes: self u16)! !

!P9Msg class methodsFor: 'decoding' stamp: 'hp9 12/1/2026'!
from: aByteArray
	"A T-message (the whole message, size included)."
	^ self new decode: (P9Buf on: aByteArray)! !

!P9Msg methodsFor: 'decoding' stamp: 'hp9 12/1/2026'!
decode: b
	| n |
	b u32.
	type := b u8.
	tag := b u16.
	type = 100 ifTrue: [msize := b u32. version := b string].
	type = 102 ifTrue: [fid := b u32. uname := b string. aname := b string].
	type = 104 ifTrue: [fid := b u32. b u32. uname := b string. aname := b string].
	type = 108 ifTrue: [oldtag := b u16].
	type = 110 ifTrue: [
		fid := b u32. newfid := b u32. n := b u16.
		wnames := (1 to: n) collect: [:i | b string]].
	type = 112 ifTrue: [fid := b u32. mode := b u8].
	type = 114 ifTrue: [fid := b u32. name := b string. perm := b u32. mode := b u8].
	type = 116 ifTrue: [fid := b u32. offset := b u64. count := b u32].
	type = 118 ifTrue: [fid := b u32. offset := b u64. count := b u32. data := b bytes: count].
	(#(120 122 124) includes: type) ifTrue: [fid := b u32].
	type = 126 ifTrue: [fid := b u32. stat := b bytes: b u16]! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
type
	^ type! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
tag
	^ tag! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
fid
	^ fid! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
newfid
	^ newfid! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
msize
	^ msize! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
version
	^ version! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
wnames
	^ wnames! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
mode
	^ mode! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
perm
	^ perm! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
name
	^ name! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
offset
	^ offset! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
count
	^ count! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
data
	^ data! !

!P9Msg methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
oldtag
	^ oldtag! !

!P9Out class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
new
	^ super new setStream! !

!P9Out methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setStream
	stream := WriteStream on: (ByteArray new: 256)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
u8: n
	stream nextPut: (n bitAnd: 255)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
u16: n
	self u8: n; u8: (n bitShift: -8)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
u32: n
	self u16: (n bitAnd: 16rFFFF); u16: (n bitShift: -16)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
u64: n
	self u32: (n bitAnd: 16rFFFFFFFF); u32: (n bitShift: -32)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
bytes: aByteArray
	stream nextPutAll: aByteArray! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
string: aString
	| b |
	b := (Plan9 toUtf8: aString) asByteArray.
	self u16: b size; bytes: b! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
qid: aNode server: aServer
	self u8: (aNode isDirectory ifTrue: [16r80] ifFalse: [0]).
	self u32: 0.
	self u64: (aServer qidFor: aNode)! !

!P9Out methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
contents
	^ stream contents! !

!P9Out class methodsFor: 'messages' stamp: 'hp9 12/1/2026'!
type: type tag: tag with: aBlock
	"A whole R-message: size[4] type[1] tag[2], then what aBlock writes."
	| body out |
	body := self new.
	aBlock value: body.
	out := self new.
	out u32: body contents size + 7; u8: type; u16: tag; bytes: body contents.
	^ out contents! !

!P9Out class methodsFor: 'messages' stamp: 'hp9 12/1/2026'!
stat: aNode server: aServer
	"A stat entry, its size[2] included."
	| s out |
	s := self new.
	s u16: 0; u32: 0.
	s qid: aNode server: aServer.
	s u32: aNode permissions.
	s u32: aServer startTime; u32: aServer startTime.
	s u64: aNode length.
	s string: aNode name.
	s string: aServer user; string: aServer user; string: aServer user.
	out := self new.
	out u16: s contents size; bytes: s contents.
	^ out contents! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
node
	^ node! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
node: aNode
	node := aNode.
	isOpen := false.
	dirty := false! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
isOpen
	^ isOpen == true! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
mode
	^ mode! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
openMode: anInteger
	mode := anInteger.
	isOpen := true! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
snapshot
	^ snapshot! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
snapshot: aByteArray
	snapshot := aByteArray! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
state
	^ state! !

!P9Fid methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
state: anObject
	state := anObject! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
buffer
	^ buffer! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
buffer: aByteArray
	buffer := aByteArray! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
markDirty
	dirty := true! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
markClean
	dirty := false! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
isDirty
	^ dirty == true! !

!P9Fid methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
write: bytes at: offset
	"Write into the fid's copy of the file (committed at clunk)."
	| end new |
	buffer ifNil: [buffer := ByteArray new].
	end := offset + bytes size.
	end > buffer size ifTrue: [
		new := ByteArray new: end.
		new replaceFrom: 1 to: buffer size with: buffer startingAt: 1.
		buffer := new].
	buffer replaceFrom: offset + 1 to: end with: bytes startingAt: 1.
	dirty := true! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
name
	^ name! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
name: aString
	name := aString! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
parent
	^ parent ifNil: [self]! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
parent: aNode
	parent := aNode! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
path
	"The node's path from the root, which names its qid."
	parent ifNil: [^ '/'].
	^ parent path = '/' ifTrue: ['/', name] ifFalse: [parent path, '/', name]! !

!P9Node methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isDirectory
	^ false! !

!P9Node methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isWritable
	^ false! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
permissions
	self isDirectory ifTrue: [^ Plan9 DMDIR + 8r775].
	^ self isWritable ifTrue: [8r664] ifFalse: [8r444]! !

!P9Node methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
length
	^ 0! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
open: aFid mode: aMode
	"Opening for reading takes a snapshot of the text, read at any offset until clunk."
	(aMode bitAnd: 3) ~= 1 ifTrue: [aFid snapshot: self readBytes].
	((aMode bitAnd: 3) ~= 0 and: [self isWritable not]) ifTrue: [^ self error: 'permission denied'].
	(aMode bitAnd: Plan9 OTRUNC) ~= 0
		ifTrue: [aFid buffer: ByteArray new; markDirty]
		ifFalse: [(aMode bitAnd: 3) ~= 0 ifTrue: [aFid buffer: self readBytes]]! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
readBytes
	^ ByteArray new! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
read: aFid offset: offset count: count
	"Bytes, or #wait to answer later (follow files)."
	| s |
	s := aFid snapshot ifNil: [ByteArray new].
	offset >= s size ifTrue: [^ ByteArray new].
	^ s copyFrom: offset + 1 to: (offset + count min: s size)! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
write: aFid offset: offset data: bytes
	"Answer the count written. By default writes edit the fid's copy, committed at clunk."
	aFid write: bytes at: offset.
	^ bytes size! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
clunk: aFid
	aFid isDirty ifTrue: [self commit: (Plan9 fromUtf8: aFid buffer)]! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
commit: aString
	^ self error: 'read-only file'! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
remove
	^ self error: 'permission denied'! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
childNamed: aString
	^ nil! !

!P9Node methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
create: aString perm: perm
	^ self error: 'permission denied'! !

!P9DirNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString children: aBlock
	^ self new name: aString; children: aBlock lookup: nil; yourself! !

!P9DirNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString children: aBlock lookup: lookupBlock
	^ self new name: aString; children: aBlock lookup: lookupBlock; yourself! !

!P9DirNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
children: aBlock lookup: lookup
	"aBlock answers the children (made fresh each time); lookup, if given, finds one by name
	without making them all."
	childrenBlock := aBlock.
	lookupBlock := lookup! !

!P9DirNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
onCreate: aBlock
	"aBlock value: name value: perm answers the new child (or fails)."
	createBlock := aBlock! !

!P9DirNode methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isDirectory
	^ true! !

!P9DirNode methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
children
	^ (childrenBlock value) do: [:c | c parent: self]; yourself! !

!P9DirNode methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
childNamed: aString
	| c |
	c := lookupBlock
		ifNil: [childrenBlock value detect: [:each | each name = aString] ifNone: [nil]]
		ifNotNil: [lookupBlock value: aString].
	c ifNotNil: [c parent: self].
	^ c! !

!P9DirNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
create: aString perm: perm
	| c |
	createBlock ifNil: [^ self error: 'permission denied'].
	c := createBlock value: aString value: perm.
	c parent: self.
	^ c! !

!P9DirNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
open: aFid mode: aMode
	(aMode bitAnd: 3) ~= 0 ifTrue: [^ self error: 'is a directory']! !

!P9TextNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString get: getBlock
	^ self new name: aString; get: getBlock set: nil; yourself! !

!P9TextNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString get: getBlock set: setBlock
	^ self new name: aString; get: getBlock set: setBlock; yourself! !

!P9TextNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
get: aGetBlock set: aSetBlock
	"aGetBlock answers the text (a String, Squeak newlines); aSetBlock takes the new text when a
	writer closes the file."
	getBlock := aGetBlock.
	setBlock := aSetBlock! !

!P9TextNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
onRemove: aBlock
	removeBlock := aBlock! !

!P9TextNode methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isWritable
	^ setBlock notNil! !

!P9TextNode methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
length
	^ self readBytes size! !

!P9TextNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
readBytes
	^ (Plan9 toUtf8: (Plan9 toPlan9Lines: getBlock value asString)) asByteArray! !

!P9TextNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
commit: aString
	setBlock ifNil: [^ self error: 'read-only file'].
	setBlock value: (Plan9 toSqueakLines: aString).
	"new source lives in the changes file: read back, it must be on disk"
	Smalltalk forceChangesToDisk! !

!P9TextNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
write: aFid offset: offset data: bytes
	"A write smaller than a full 8 KB message, at offset 0, is the whole file (echo, cp and acme
	write in 8 KB pieces): apply it now, so an error (a method that does not compile) is the
	write's error, which rc and acme show. Larger files are applied at clunk."
	aFid write: bytes at: offset.
	(setBlock notNil and: [offset = 0 and: [bytes size < 8192]]) ifTrue: [
		aFid markClean.
		self commit: (Plan9 fromUtf8: aFid buffer)].
	^ bytes size! !

!P9TextNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
remove
	removeBlock ifNil: [^ self error: 'permission denied'].
	removeBlock value! !

!P9CtlNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString get: getBlock command: commandBlock
	^ self new name: aString; get: getBlock command: commandBlock; yourself! !

!P9CtlNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
get: aGetBlock command: aCommandBlock
	"Each write is a command (its lines, one by one), run at once: an error is the write's error."
	getBlock := aGetBlock.
	commandBlock := aCommandBlock! !

!P9CtlNode methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isWritable
	^ commandBlock notNil! !

!P9CtlNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
readBytes
	^ getBlock
		ifNil: [ByteArray new]
		ifNotNil: [(Plan9 toUtf8: (Plan9 toPlan9Lines: getBlock value asString)) asByteArray]! !

!P9CtlNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
open: aFid mode: aMode
	((aMode bitAnd: 3) ~= 0 and: [commandBlock isNil]) ifTrue: [^ self error: 'permission denied'].
	(aMode bitAnd: 3) ~= 1 ifTrue: [aFid snapshot: self readBytes]! !

!P9CtlNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
write: aFid offset: offset data: bytes
	((Plan9 fromUtf8: bytes) lines reject: [:l | l withBlanksTrimmed isEmpty])
		do: [:line | commandBlock value: line withBlanksTrimmed].
	^ bytes size! !

!P9CtlNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
clunk: aFid! !

!P9LogNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
name: aString log: aLog
	^ self new name: aString; setLog: aLog; yourself! !

!P9LogNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setLog: aLog
	log := aLog! !

!P9LogNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
open: aFid mode: aMode
	(aMode bitAnd: 3) ~= 0 ifTrue: [^ self error: 'permission denied']! !

!P9LogNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
read: aFid offset: offset count: count
	"What the log has from offset on, else wait for more."
	| b |
	b := log bytesFrom: offset count: count.
	^ b isEmpty ifTrue: [#wait] ifFalse: [b]! !

!P9EvalDataNode class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
session: aSession
	^ self new name: 'data'; setSession: aSession; yourself! !

!P9EvalDataNode methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setSession: aSession
	session := aSession! !

!P9EvalDataNode methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isWritable
	^ true! !

!P9EvalDataNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
open: aFid mode: aMode! !

!P9EvalDataNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
read: aFid offset: offset count: count
	| s |
	s := (Plan9 toUtf8: (Plan9 toPlan9Lines: session result)) asByteArray.
	offset >= s size ifTrue: [^ ByteArray new].
	^ s copyFrom: offset + 1 to: (offset + count min: s size)! !

!P9EvalDataNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
write: aFid offset: offset data: bytes
	"Each write is one expression, evaluated now; an error is the write's error."
	session evaluate: (Plan9 toSqueakLines: (Plan9 fromUtf8: bytes)).
	^ bytes size! !

!P9EvalDataNode methodsFor: 'operations' stamp: 'hp9 12/1/2026'!
clunk: aFid! !

!P9Log class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
new
	^ super new setLimit: 1000000! !

!P9Log methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setLimit: n
	text := ByteArray new.
	base := 0.
	limit := n! !

!P9Log methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
append: aString
	| drop |
	text := text, (Plan9 toUtf8: (Plan9 toPlan9Lines: aString)) asByteArray.
	text size > limit ifTrue: [
		drop := text size - (limit // 2).
		text := text copyFrom: drop + 1 to: text size.
		base := base + drop]! !

!P9Log methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
bytesFrom: offset count: count
	"Offsets count from the first byte ever logged; dropped text is skipped."
	| start |
	start := (offset - base) max: 0.
	start >= text size ifTrue: [^ ByteArray new].
	^ text copyFrom: start + 1 to: (start + count min: text size)! !

!P9Log methodsFor: 'updating' stamp: 'hp9 12/1/2026'!
update: aSymbol
	"Transcript changed: #appendEntry; its contents are the new entry."
	aSymbol == #appendEntry ifTrue: [self append: Transcript contents]! !

!P9EvalSession class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
number: n
	^ self new setNumber: n! !

!P9EvalSession methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setNumber: n
	number := n.
	result := ''! !

!P9EvalSession methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
number
	^ number! !

!P9EvalSession methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
result
	^ result! !

!P9EvalSession methodsFor: 'evaluating' stamp: 'hp9 12/1/2026'!
evaluate: aString
	"Evaluate aString; its printString (with a newline) is the result. Errors are signalled."
	| value |
	result := ''.
	value := [Compiler evaluate: aString for: nil notifying: nil logged: false]
		on: SyntaxErrorNotification
		do: [:e | ^ self error: 'syntax error: ', e messageText].
	result := value printString, (String with: Character lf)! !

!P9Server class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
root: aNode
	^ self new setRoot: aNode! !

!P9Server methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setRoot: aNode
	root := aNode.
	fids := Dictionary new.
	pending := OrderedCollection new.
	qids := Dictionary new.
	msize := 8192 + 24.
	buffer := ByteArray new.
	running := false! !

!P9Server methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
qidFor: aNode
	"Qids are numbered by path, so a node made again (nodes are made per walk) has the same qid."
	^ qids at: aNode path ifAbsentPut: [qids size + 1]! !

!P9Server methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
startTime
	^ 1796000000! !

!P9Server methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
user
	^ [Plan9 user] on: Error do: [:e | 'squeak']! !

!P9Server methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
srvName
	^ srvName! !

!P9Server methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
isRunning
	^ running! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/1/2026'!
postAs: aName
	"Make a pipe, post one end as /srv/aName, serve 9P on the other in a Smalltalk process."
	| p |
	p := Plan9 pipe.
	fd := p at: 1.
	srvFd := Plan9 post: (p at: 2) as: aName.
	Plan9 close: (p at: 2).
	srvName := aName.
	reader := P9AsyncReader on: fd max: 65536 + 24.
	running := true.
	process := [self serve] newProcess.
	process priority: Processor userSchedulingPriority; name: 'squeakfs'.
	process resume! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/1/2026'!
stop
	running := false.
	reader ifNotNil: [reader stop. reader := nil].
	srvFd ifNotNil: [[Plan9 close: srvFd] on: P9Error do: [:e | ]. srvFd := nil].
	fd ifNotNil: [[Plan9 close: fd] on: P9Error do: [:e | ]. fd := nil].
	(process notNil and: [process ~~ Processor activeProcess]) ifTrue: [process terminate].
	process := nil! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/2/2026'!
serve
	"Read messages (a read on the pipe is one write by the mount driver, but they are joined
	and split by size to be safe). When no blocking reads are pending, wait directly on the
	async reader semaphore with zero polling; otherwise retry pending reads every 250 ms."
	| chunk |
	[running] whileTrue: [
		[chunk := pending isEmpty
			ifTrue: [reader next]
			ifFalse: [reader nextTimeout: 250].
		 chunk ifNil: [running := false] ifNotNil: [
			chunk == #none ifFalse: [buffer := buffer, chunk. self handleBuffered].
			self retryPending]]
			on: Error
			do: [:e |
				Transcript show: 'squeakfs: ', (P9Squeakfs describe: e); cr.
				running := false]]! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/1/2026'!
handleBuffered
	| size msg |
	[buffer size >= 4 and: [buffer size >= (size := (P9Buf on: buffer) u32)]] whileTrue: [
		msg := buffer copyFrom: 1 to: size.
		buffer := buffer copyFrom: size + 1 to: buffer size.
		self handle: (P9Msg from: msg)]! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/1/2026'!
handle: m
	| r |
	r := [self dispatch: m]
		on: Error
		do: [:e | self error: m tag text: (P9Squeakfs describe: e)].
	r ifNotNil: [self send: r]! !

!P9Server methodsFor: 'running' stamp: 'hp9 12/1/2026'!
send: bytes
	| pos |
	pos := 1.
	[pos <= bytes size] whileTrue: [
		pos := pos + (Plan9 write: fd from: bytes startingAt: pos count: bytes size - pos + 1)]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
error: tag text: aString
	^ P9Out type: 107 tag: tag with: [:o | o string: (aString asString first: (aString size min: 200))]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
dispatch: m
	"Answer the reply, or nil when it is sent later (a waiting read)."
	| t |
	t := m type.
	t = 100 ifTrue: [^ self version: m].
	t = 102 ifTrue: [^ self error: m tag text: 'no authentication required'].
	t = 104 ifTrue: [^ self attach: m].
	t = 108 ifTrue: [^ self flush: m].
	t = 110 ifTrue: [^ self walk: m].
	t = 112 ifTrue: [^ self open: m].
	t = 114 ifTrue: [^ self create: m].
	t = 116 ifTrue: [^ self read: m].
	t = 118 ifTrue: [^ self write: m].
	t = 120 ifTrue: [^ self clunk: m].
	t = 122 ifTrue: [^ self remove: m].
	t = 124 ifTrue: [^ self stat: m].
	t = 126 ifTrue: [^ P9Out type: 127 tag: m tag with: [:o | ]].
	^ self error: m tag text: 'bad message type'! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
fid: n
	^ fids at: n ifAbsent: [self error: 'unknown fid']! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
version: m
	fids := Dictionary new.
	pending := OrderedCollection new.
	msize := m msize min: 65536 + 24.
	^ P9Out type: 101 tag: m tag with: [:o |
		o u32: msize.
		o string: ((m version beginsWith: '9P2000') ifTrue: ['9P2000'] ifFalse: ['unknown'])]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
attach: m
	fids at: m fid put: (P9Fid new node: root; yourself).
	^ P9Out type: 105 tag: m tag with: [:o | o qid: root server: self]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
flush: m
	pending := pending reject: [:p | (p at: 1) tag = m oldtag].
	^ P9Out type: 109 tag: m tag with: [:o | ]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
walk: m
	| node found next |
	node := (self fid: m fid) node.
	found := OrderedCollection new.
	m wnames do: [:n |
		next := n = '..'
			ifTrue: [node parent]
			ifFalse: [node isDirectory ifTrue: [node childNamed: (P9Squeakfs fromFileName: n)] ifFalse: [nil]].
		next ifNil: [
			found isEmpty ifTrue: [^ self error: m tag text: 'file does not exist'].
			^ self walkReply: m qids: found].
		found add: next.
		node := next].
	fids at: m newfid put: (P9Fid new node: node; yourself).
	^ self walkReply: m qids: found! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
walkReply: m qids: nodes
	^ P9Out type: 111 tag: m tag with: [:o |
		o u16: nodes size.
		nodes do: [:n | o qid: n server: self]]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
open: m
	| f |
	f := self fid: m fid.
	f node open: f mode: m mode.
	f openMode: m mode.
	^ P9Out type: 113 tag: m tag with: [:o | o qid: f node server: self; u32: 0]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
create: m
	| f node |
	f := self fid: m fid.
	node := f node create: (P9Squeakfs fromFileName: m name) perm: m perm.
	f node: node.
	f buffer: ByteArray new.
	f openMode: m mode.
	^ P9Out type: 115 tag: m tag with: [:o | o qid: node server: self; u32: 0]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
read: m
	| f data |
	f := self fid: m fid.
	data := f node isDirectory
		ifTrue: [self dirRead: f offset: m offset count: m count]
		ifFalse: [f node read: f offset: m offset count: (m count min: msize - 24)].
	data == #wait ifTrue: [pending add: (Array with: m with: f). ^ nil].
	^ P9Out type: 117 tag: m tag with: [:o | o u32: data size; bytes: data]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
dirRead: f offset: offset count: count
	"Whole stat entries from offset (entries are fixed at the read from offset 0)."
	| all out pos s |
	(offset = 0 or: [f snapshot isNil]) ifTrue: [
		all := WriteStream on: (ByteArray new: 4096).
		f node children do: [:c | all nextPutAll: (P9Out stat: c server: self)].
		f snapshot: all contents].
	all := f snapshot.
	out := WriteStream on: (ByteArray new: count).
	pos := offset + 1.
	[pos + 1 <= all size and: [
		s := (all at: pos) + ((all at: pos + 1) bitShift: 8) + 2.
		out size + s <= count]] whileTrue: [
			out nextPutAll: (all copyFrom: pos to: pos + s - 1).
			pos := pos + s].
	^ out contents! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
retryPending
	| still data |
	pending isEmpty ifTrue: [^ self].
	still := OrderedCollection new.
	pending do: [:p | | m f |
		m := p at: 1. f := p at: 2.
		data := [f node read: f offset: m offset count: (m count min: msize - 24)]
			on: Error do: [:e | ByteArray new].
		data == #wait
			ifTrue: [still add: p]
			ifFalse: [self send: (P9Out type: 117 tag: m tag with: [:o | o u32: data size; bytes: data])]].
	pending := still! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
write: m
	| f n |
	f := self fid: m fid.
	n := f node write: f offset: m offset data: m data.
	^ P9Out type: 119 tag: m tag with: [:o | o u32: n]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
clunk: m
	| f |
	f := self fid: m fid.
	fids removeKey: m fid.
	pending := pending reject: [:p | (p at: 2) == f].
	f isOpen ifTrue: [f node clunk: f].
	^ P9Out type: 121 tag: m tag with: [:o | ]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
remove: m
	| f |
	f := self fid: m fid.
	fids removeKey: m fid.
	f node remove.
	^ P9Out type: 123 tag: m tag with: [:o | ]! !

!P9Server methodsFor: 'replies' stamp: 'hp9 12/1/2026'!
stat: m
	| s |
	s := P9Out stat: (self fid: m fid) node server: self.
	^ P9Out type: 125 tag: m tag with: [:o | o u16: s size; bytes: s]! !

!P9Squeakfs class methodsFor: 'names' stamp: 'hp9 12/1/2026'!
describe: anException
	"An error's text for Plan 9 (some, like ZeroDivide, have an empty messageText)."
	| t |
	t := anException messageText.
	(t isNil or: [t isEmpty]) ifTrue: [t := anException description].
	^ t asString withBlanksTrimmed! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
start
	"Serve the image as /srv/squeak.$user (replacing an older one). Answer the server."
	self stop.
	Plan9 setUpImage.
	self installTranscriptLog.
	Server := P9Server root: self root.
	Server postAs: 'squeak.', Plan9 user.
	^ Server! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
stop
	Server ifNotNil: [Server stop. Server := nil]! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
server
	^ Server! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
startUp: resuming
	"At image start, serve again (the pipe from before the snapshot is gone), unless
	$squeakfs is 0."
	resuming ifFalse: [^ self].
	Server := nil.
	(Plan9 env: 'squeakfs') = '0' ifTrue: [^ self].
	[self start] on: Error do: [:e | Transcript show: 'squeakfs: ', e messageText; cr]! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
shutDown: quitting
	quitting ifTrue: [self stop]! !

!P9Squeakfs class methodsFor: 'serving' stamp: 'hp9 12/1/2026'!
installTranscriptLog
	TranscriptLog ifNil: [TranscriptLog := P9Log new].
	(Transcript dependents includes: TranscriptLog) ifFalse: [Transcript addDependent: TranscriptLog]! !

!P9Squeakfs class methodsFor: 'names' stamp: 'hp9 12/1/2026'!
toFileName: aString
	"A / cannot be in a file name: show it as U+2215."
	^ aString asString collect: [:c | c = $/ ifTrue: [Character value: 16r2215] ifFalse: [c]]! !

!P9Squeakfs class methodsFor: 'names' stamp: 'hp9 12/1/2026'!
fromFileName: aString
	^ aString collect: [:c | c asInteger = 16r2215 ifTrue: [$/] ifFalse: [c]]! !

!P9Squeakfs class methodsFor: 'ui' stamp: 'hp9 12/1/2026'!
inUI: aBlock
	"Morphic is changed only from its own process."
	WorldState addDeferredUIMessage: aBlock! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
root
	| root |
	root := P9DirNode name: '/' children: [{
		self ctlNode.
		P9LogNode name: 'transcript' log: TranscriptLog.
		self evalDir.
		self classesDir.
		self categoriesDir.
		self windowsDir.
		self processesDir}].
	^ root! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
ctlNode
	^ P9CtlNode
		name: 'ctl'
		get: [String streamContents: [:s |
			s nextPutAll: 'image ', Smalltalk imageName; cr.
			s nextPutAll: 'version ', SystemVersion current version; cr.
			s nextPutAll: 'vm ', ([Smalltalk vmVersion asString] on: Error do: [:e | '?']); cr.
			s nextPutAll: 'memory ', Smalltalk bytesLeft printString, ' bytes free'; cr.
			s nextPutAll: 'classes ', Smalltalk allClassesAndTraits size printString; cr]]
		command: [:line |
			line = 'gc' ifTrue: [Smalltalk garbageCollect] ifFalse: [
			line = 'save' ifTrue: [self inUI: [Smalltalk snapshot: true andQuit: false]] ifFalse: [
			line = 'quit' ifTrue: [self inUI: [Smalltalk snapshot: false andQuit: true]] ifFalse: [
			self error: 'unknown command: ', line]]]]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
evalDir
	Evals ifNil: [Evals := Dictionary new. NextEval := 0].
	^ P9DirNode
		name: 'eval'
		children: [{self evalClone}, (Evals keys asSortedCollection asArray collect: [:n | self evalSessionDir: (Evals at: n)])]
		lookup: [:n |
			n = 'clone'
				ifTrue: [self evalClone]
				ifFalse: [(Evals at: (n asNumber ifNil: [-1]) ifAbsent: [nil])
					ifNotNil: [:session | self evalSessionDir: session]]]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
evalClone
	"Opening clone makes a new evaluation; reading it gives its number."
	^ P9CtlNode name: 'clone' get: [| n |
		n := NextEval := NextEval + 1.
		Evals at: n put: (P9EvalSession number: n).
		n printString, (String with: Character cr)] command: nil! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
evalSessionDir: session
	^ P9DirNode name: session number printString children: [{
		P9EvalDataNode session: session.
		P9CtlNode name: 'ctl' get: nil command: [:line |
			line = 'close'
				ifTrue: [Evals removeKey: session number ifAbsent: []]
				ifFalse: [self error: 'unknown command: ', line]]}]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
classesDir
	^ P9DirNode
		name: 'classes'
		children: [(Smalltalk allClassesAndTraits collect: [:c | self classDir: c]) asArray]
		lookup: [:n | (Smalltalk at: n asSymbol ifAbsent: [nil])
			ifNotNil: [:c | (c isBehavior and: [c name = n]) ifTrue: [self classDir: c] ifFalse: [nil]]]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
classDir: aClass
	^ P9DirNode name: aClass name asString children: [{
		P9TextNode name: 'definition'
			get: [aClass definition]
			set: [:s | Compiler evaluate: s for: nil notifying: nil logged: true].
		P9TextNode name: 'comment'
			get: [aClass comment ifNil: ['']]
			set: [:s | aClass comment: s withBlanksTrimmed].
		P9TextNode name: 'category' get: [aClass category asString, (String with: Character cr)].
		self methodsDir: aClass.
		P9DirNode name: 'class' children: [{self methodsDir: aClass class}]}]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
methodsDir: aBehavior
	"mkdir in methods adds a protocol."
	| dir |
	dir := P9DirNode name: 'methods' children: [
		aBehavior organization categories asArray collect: [:cat | self protocolDir: cat of: aBehavior]].
	dir onCreate: [:n :perm |
		(perm bitAnd: Plan9 DMDIR) = 0 ifTrue: [self error: 'methods holds protocols (directories)'].
		aBehavior organization addCategory: n asSymbol.
		self protocolDir: n asSymbol of: aBehavior].
	^ dir! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
protocolDir: protocol of: aBehavior
	| dir |
	dir := P9DirNode
		name: (self toFileName: protocol)
		children: [(aBehavior organization listAtCategoryNamed: protocol) asArray
			collect: [:sel | self methodNode: sel of: aBehavior in: protocol]]
		lookup: [:n | | sel |
			sel := n asSymbol.
			(aBehavior includesSelector: sel)
				ifTrue: [self methodNode: sel of: aBehavior in: protocol]
				ifFalse: [nil]].
	dir onCreate: [:n :perm | self newMethodNode: n of: aBehavior in: protocol].
	^ dir! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
methodNode: selector of: aBehavior in: protocol
	| node |
	node := P9TextNode
		name: (self toFileName: selector)
		get: [(aBehavior sourceCodeAt: selector) asString, (String with: Character cr)]
		set: [:s | self compile: s in: aBehavior classified: protocol].
	node onRemove: [aBehavior removeSelector: selector].
	^ node! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
newMethodNode: fileName of: aBehavior in: protocol
	"A new method's file: its source, written then closed, is compiled into protocol."
	^ P9TextNode
		name: fileName
		get: ['']
		set: [:s | self compile: s in: aBehavior classified: protocol]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
compile: source in: aBehavior classified: protocol
	| text |
	text := source withBlanksTrimmed.
	text isEmpty ifTrue: [^ self].
	[aBehavior compile: text classified: protocol notifying: nil]
		on: SyntaxErrorNotification
		do: [:e |
			Transcript show: 'squeakfs: ', aBehavior name, ': syntax error: ', e messageText; cr.
			^ self error: 'syntax error: ', e messageText]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
categoriesDir
	^ P9DirNode name: 'categories' children: [
		SystemOrganization categories asArray collect: [:cat |
			P9DirNode name: (self toFileName: cat) children: [
				((SystemOrganization listAtCategoryNamed: cat)
					collect: [:n | Smalltalk at: n ifAbsent: [nil]])
					select: [:c | c notNil] thenCollect: [:c | self classDir: c]]]]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
windows
	"The open system windows, numbered in the order the server first saw them."
	| ws |
	WindowIds ifNil: [WindowIds := WeakIdentityKeyDictionary new].
	ws := World submorphs select: [:m | m isKindOf: SystemWindow].
	ws do: [:w | WindowIds at: w ifAbsent: [WindowIds at: w put: (WindowIds values inject: 0 into: [:a :b | a max: b]) + 1]].
	^ ws! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
windowsDir
	^ P9DirNode name: 'windows' children: [
		(self windows collect: [:w | self windowDir: w]) asArray]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
windowDir: w
	^ P9DirNode name: (WindowIds at: w) printString children: [{
		P9TextNode name: 'label'
			get: [w label asString, (String with: Character cr)]
			set: [:s | self inUI: [w setLabel: s withBlanksTrimmed]].
		P9TextNode name: 'bounds'
			get: [| b | b := w bounds. b left printString, ' ', b top printString, ' ', b width printString, ' ', b height printString, (String with: Character cr)]
			set: [:s | | n |
				n := (s substrings collect: [:x | x asNumber]).
				n size = 4 ifFalse: [self error: 'bounds: x y width height'].
				self inUI: [w bounds: ((n at: 1) @ (n at: 2) extent: (n at: 3) @ (n at: 4))]].
		P9TextNode name: 'text' get: [
			(w allMorphs detect: [:m | m isKindOf: PluggableTextMorph] ifNone: [nil])
				ifNil: [''] ifNotNil: [:m | m text asString]].
		P9CtlNode name: 'ctl' get: nil command: [:line |
			(#('close' 'collapse' 'expand' 'front') includes: line)
				ifFalse: [self error: 'unknown command: ', line].
			self inUI: [
				line = 'close' ifTrue: [w delete].
				line = 'collapse' ifTrue: [w isCollapsed ifFalse: [w collapseOrExpand]].
				line = 'expand' ifTrue: [w isCollapsed ifTrue: [w collapseOrExpand]].
				line = 'front' ifTrue: [w activate]]]}]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
processesDir
	^ P9DirNode name: 'processes' children: [
		((Process allSubInstances reject: [:p | p isTerminated])
			collect: [:p | self processDir: p]) asArray]! !

!P9Squeakfs class methodsFor: 'tree' stamp: 'hp9 12/1/2026'!
processDir: p
	^ P9DirNode name: p identityHash printString children: [{
		P9TextNode name: 'name' get: [(p name ifNil: ['']) asString, (String with: Character cr)].
		P9TextNode name: 'priority' get: [p priority printString, (String with: Character cr)].
		P9TextNode name: 'state' get: [
			(p == Processor activeProcess
				ifTrue: ['running']
				ifFalse: [p isSuspended ifTrue: ['suspended'] ifFalse: ['waiting']]), (String with: Character cr)].
		P9CtlNode name: 'ctl' get: nil command: [:line |
			line = 'suspend' ifTrue: [p suspend] ifFalse: [
			line = 'resume' ifTrue: [p resume] ifFalse: [
			line = 'terminate' ifTrue: [p terminate] ifFalse: [
			self error: 'unknown command: ', line]]]]}]! !

Smalltalk addToStartUpList: P9Squeakfs.
Smalltalk addToShutDownList: P9Squeakfs!
