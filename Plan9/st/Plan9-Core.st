"Plan9-Core: Plan 9 from Smalltalk, through files and namespaces only (HyperPlan9, dvse/squeak
branch hyperplan9). Plan9 holds the primitives of the VM's Plan9Plugin (Plan9/plugins/Plan9Plugin);
P9File, P9Fd and P9Dir are files, descriptors and stat records; P9AsyncReader reads without
blocking the image; P9Command runs rc. Strings cross into Plan 9 as UTF-8."!

Error subclass: #P9Error
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #Plan9
	instanceVariableNames: ''
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9Dir
	instanceVariableNames: 'name uid gid muid length mode qidPath qidVers qidType atime mtime'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9Fd
	instanceVariableNames: 'fd path'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9File
	instanceVariableNames: 'path'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9AsyncReader
	instanceVariableNames: 'fd semaphore index handle atEnd'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9Command
	instanceVariableNames: 'command dir pid stdin stdout reader'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
OREAD
	^ 0! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
OWRITE
	^ 1! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
ORDWR
	^ 2! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
OTRUNC
	^ 16! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
OCEXEC
	^ 32! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
ORCLOSE
	^ 64! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
DMDIR
	^ 16r80000000! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
MREPL
	^ 0! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
MBEFORE
	^ 1! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
MAFTER
	^ 2! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
MCREATE
	^ 4! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
RFNAMEG
	^ 1! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
RFENVG
	^ 2! !

!Plan9 class methodsFor: 'constants' stamp: 'hp9 12/1/2026'!
RFCNAMEG
	^ 1024! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
errstr
	<primitive: 'primErrstr' module: 'Plan9Plugin'>
	^ 'this VM has no Plan9Plugin'! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
fail
	^ P9Error signal: self errstr! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primGetenv: name
	<primitive: 'primGetenv' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primPutenv: name value: value
	<primitive: 'primPutenv' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
nsec
	<primitive: 'primNsec' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
getpid
	<primitive: 'primGetpid' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primOpen: path mode: mode
	<primitive: 'primOpen' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primCreate: path mode: mode perm: perm
	<primitive: 'primCreate' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
close: fd
	<primitive: 'primClose' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
read: fd into: buffer startingAt: start count: count
	<primitive: 'primRead' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
write: fd from: buffer startingAt: start count: count
	<primitive: 'primWrite' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
seek: fd to: offset type: type
	<primitive: 'primSeek' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primStat: path
	<primitive: 'primStat' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primFstat: fd
	<primitive: 'primFstat' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primDirList: path
	<primitive: 'primDirList' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primRemove: path
	<primitive: 'primRemove' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primWstat: path name: newName
	<primitive: 'primWstatName' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primBind: new onto: old flags: flags
	<primitive: 'primBind' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primMount: fd onto: old flags: flags spec: aname
	<primitive: 'primMount' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primUnmount: nameOrNil from: old
	<primitive: 'primUnmount' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
rfork: flags
	<primitive: 'primRfork' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
pipe
	<primitive: 'primPipe' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primPost: fd as: name
	<primitive: 'primPost' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
asyncStart: fd semaphore: index max: max
	<primitive: 'primAsyncStart' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
asyncNext: handle
	<primitive: 'primAsyncNext' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
asyncStop: handle
	<primitive: 'primAsyncStop' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primSpawn: command in: dirOrNil
	<primitive: 'primSpawn' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'primitives' stamp: 'hp9 12/1/2026'!
primPostnote: pid note: note group: aBoolean
	<primitive: 'primPostnote' module: 'Plan9Plugin'>
	^ self fail! !

!Plan9 class methodsFor: 'strings' stamp: 'hp9 12/1/2026'!
toUtf8: aString
	"Plan 9 names and text are UTF-8; Squeak strings are characters."
	^ aString isString ifTrue: [aString squeakToUtf8] ifFalse: [aString]! !

!Plan9 class methodsFor: 'strings' stamp: 'hp9 12/1/2026'!
fromUtf8: bytes
	"Text read from Plan 9, as a Squeak string with Plan 9's newlines (Character lf)."
	^ [bytes asString utf8ToSqueak] on: Error do: [:e | bytes asString]! !

!Plan9 class methodsFor: 'strings' stamp: 'hp9 12/1/2026'!
toSqueakLines: aString
	"lf -> cr: Squeak's text morphs break lines at cr."
	^ aString collect: [:c | c = Character lf ifTrue: [Character cr] ifFalse: [c]]! !

!Plan9 class methodsFor: 'strings' stamp: 'hp9 12/1/2026'!
toPlan9Lines: aString
	"cr -> lf, for text going to Plan 9."
	^ aString collect: [:c | c = Character cr ifTrue: [Character lf] ifFalse: [c]]! !

!Plan9 class methodsFor: 'environment' stamp: 'hp9 12/1/2026'!
env: name
	"The environment variable, or nil. rc lists are NUL-separated; answer them joined by spaces."
	| v |
	v := self primGetenv: (self toUtf8: name).
	v ifNil: [^ nil].
	^ (self fromUtf8: v) collect: [:c | c = (Character value: 0) ifTrue: [$ ] ifFalse: [c]]! !

!Plan9 class methodsFor: 'environment' stamp: 'hp9 12/1/2026'!
env: name put: value
	self primPutenv: (self toUtf8: name) value: (self toUtf8: value)! !

!Plan9 class methodsFor: 'environment' stamp: 'hp9 12/1/2026'!
user
	^ (self env: 'user') ifNil: [(P9File named: '/dev/user') contents]! !

!Plan9 class methodsFor: 'environment' stamp: 'hp9 12/1/2026'!
sysname
	^ (P9File named: '/dev/sysname') contents! !

!Plan9 class methodsFor: 'image' stamp: 'hp9 12/1/2026'!
setUpImage
	"Compiling from squeakfs or a script must not stop to ask for author initials (a dialog
	nobody may be there to answer): use the Plan 9 user's name."
	Utilities authorInitialsPerSe isEmpty ifTrue: [
		Utilities setAuthorInitials: ([self user] on: Error do: [:e | 'plan9'])]! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
open: path mode: mode
	^ self primOpen: (self toUtf8: path) mode: mode! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
create: path mode: mode perm: perm
	^ self primCreate: (self toUtf8: path) mode: mode perm: perm! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
stat: path
	^ P9Dir fromArray: (self primStat: (self toUtf8: path))! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
dirList: path
	"Every entry of the directory (unions included), sorted by name."
	^ ((self primDirList: (self toUtf8: path)) collect: [:a | P9Dir fromArray: a])
		asSortedCollection: [:a :b | a name <= b name]! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
remove: path
	self primRemove: (self toUtf8: path)! !

!Plan9 class methodsFor: 'files' stamp: 'hp9 12/1/2026'!
rename: path to: newName
	self primWstat: (self toUtf8: path) name: (self toUtf8: newName)! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
bind: new onto: old flags: flags
	self primBind: (self toUtf8: new) onto: (self toUtf8: old) flags: flags! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
bind: new onto: old
	self bind: new onto: old flags: self MREPL! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
mount: fd onto: old flags: flags spec: aname
	self primMount: fd onto: (self toUtf8: old) flags: flags spec: (self toUtf8: aname)! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
mountSrv: srvName onto: old
	"Mount /srv/srvName on old, like mount(1)."
	| fd |
	fd := self open: '/srv/', srvName mode: self ORDWR.
	[self mount: fd onto: old flags: self MREPL spec: ''] ensure: [self close: fd]! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
unmount: nameOrNil from: old
	self primUnmount: (nameOrNil ifNotNil: [self toUtf8: nameOrNil]) from: (self toUtf8: old)! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
forkNamespace
	"From now on the image's binds and mounts are its own (rfork(RFNAMEG))."
	self rfork: self RFNAMEG! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
ns
	"The image's namespace, as ns(1) prints it."
	^ (P9File named: '/proc/', self getpid printString, '/ns') contents! !

!Plan9 class methodsFor: 'namespace' stamp: 'hp9 12/1/2026'!
post: fd as: name
	"Post fd as /srv/name; answer the /srv file's fd (closing it removes the entry)."
	^ self primPost: fd as: (self toUtf8: name)! !

!Plan9 class methodsFor: 'processes' stamp: 'hp9 12/1/2026'!
rc: command
	"Run command with rc and answer its output (stdout and stderr). The calling Smalltalk process
	waits; others run on."
	^ P9Command run: command! !

!Plan9 class methodsFor: 'processes' stamp: 'hp9 12/1/2026'!
postnote: note to: pid group: aBoolean
	self primPostnote: pid note: (self toUtf8: note) group: aBoolean! !

!P9Dir class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
fromArray: anArray
	^ self new setFrom: anArray! !

!P9Dir methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setFrom: a
	name := Plan9 fromUtf8: (a at: 1).
	uid := Plan9 fromUtf8: (a at: 2).
	gid := Plan9 fromUtf8: (a at: 3).
	muid := Plan9 fromUtf8: (a at: 4).
	length := a at: 5.
	mode := a at: 6.
	qidPath := a at: 7.
	qidVers := a at: 8.
	qidType := a at: 9.
	atime := a at: 10.
	mtime := a at: 11! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
name
	^ name! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
uid
	^ uid! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
gid
	^ gid! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
muid
	^ muid! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
length
	^ length! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
mode
	^ mode! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
qidPath
	^ qidPath! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
qidVers
	^ qidVers! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
mtime
	^ mtime! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
isDirectory
	^ (mode bitAnd: Plan9 DMDIR) ~= 0! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
modifiedTime
	"mtime is seconds since 1970; Squeak counts from 1901."
	^ DateAndTime fromSeconds: mtime + 2177452800! !

!P9Dir methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
modeString
	"As ls -l prints it: d (directory), a (append only), l (exclusive) or -, then rwx three times."
	| s bits |
	s := WriteStream on: String new.
	s nextPut: (self isDirectory
		ifTrue: [$d]
		ifFalse: [(mode bitAnd: 16r40000000) ~= 0
			ifTrue: [$a]
			ifFalse: [(mode bitAnd: 16r20000000) ~= 0 ifTrue: [$l] ifFalse: [$-]]]).
	#(6 3 0) do: [:shift |
		bits := (mode bitShift: shift negated) bitAnd: 7.
		s nextPut: ((bits bitAnd: 4) ~= 0 ifTrue: [$r] ifFalse: [$-]).
		s nextPut: ((bits bitAnd: 2) ~= 0 ifTrue: [$w] ifFalse: [$-]).
		s nextPut: ((bits bitAnd: 1) ~= 0 ifTrue: [$x] ifFalse: [$-])].
	^ s contents! !

!P9Dir methodsFor: 'printing' stamp: 'hp9 12/1/2026'!
lsLine
	"One line of ls -l."
	^ self modeString, ' ', uid, ' ', gid, ' ', (length printString padded: #left to: 9 with: $ ), ' ', name! !

!P9Dir methodsFor: 'printing' stamp: 'hp9 12/1/2026'!
printOn: aStream
	aStream nextPutAll: 'P9Dir('; nextPutAll: self lsLine; nextPut: $)! !

!P9Fd class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
open: path mode: mode
	^ self new setFd: (Plan9 open: path mode: mode) path: path! !

!P9Fd class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
create: path mode: mode perm: perm
	^ self new setFd: (Plan9 create: path mode: mode perm: perm) path: path! !

!P9Fd class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
fd: anInteger
	^ self new setFd: anInteger path: nil! !

!P9Fd methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setFd: anInteger path: aString
	fd := anInteger.
	path := aString! !

!P9Fd methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
fd
	^ fd! !

!P9Fd methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
path
	^ path! !

!P9Fd methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
read: count
	"One read of up to count bytes; empty at end of file."
	| buf n |
	buf := ByteArray new: count.
	n := Plan9 read: fd into: buf startingAt: 1 count: count.
	^ n = count ifTrue: [buf] ifFalse: [buf copyFrom: 1 to: n]! !

!P9Fd methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
readAll
	| out chunk |
	out := WriteStream on: (ByteArray new: 8192).
	[(chunk := self read: 8192) isEmpty] whileFalse: [out nextPutAll: chunk].
	^ out contents! !

!P9Fd methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
contents
	^ Plan9 fromUtf8: self readAll! !

!P9Fd methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
write: aStringOrBytes
	"Write all of it (strings as UTF-8), in writes of at most 8 KB."
	| bytes pos n |
	bytes := (Plan9 toUtf8: aStringOrBytes) asByteArray.
	pos := 1.
	[pos <= bytes size] whileTrue: [
		n := Plan9 write: fd from: bytes startingAt: pos count: (bytes size - pos + 1 min: 8192).
		pos := pos + n].
	^ bytes size! !

!P9Fd methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
nextPutAll: aString
	^ self write: aString! !

!P9Fd methodsFor: 'positioning' stamp: 'hp9 12/1/2026'!
seek: offset
	^ Plan9 seek: fd to: offset type: 0! !

!P9Fd methodsFor: 'positioning' stamp: 'hp9 12/1/2026'!
seekEnd
	^ Plan9 seek: fd to: 0 type: 2! !

!P9Fd methodsFor: 'closing' stamp: 'hp9 12/1/2026'!
close
	fd ifNotNil: [Plan9 close: fd. fd := nil]! !

!P9Fd methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
stat
	^ P9Dir fromArray: (Plan9 primFstat: fd)! !

!P9File class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
named: aPath
	^ self new setPath: aPath! !

!P9File methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setPath: aPath
	path := aPath! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
path
	^ path! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
name
	| i |
	path = '/' ifTrue: [^ '/'].
	i := path findLast: [:c | c = $/].
	^ path copyFrom: i + 1 to: path size! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
parent
	| i |
	i := path findLast: [:c | c = $/].
	i <= 1 ifTrue: [^ P9File named: '/'].
	^ P9File named: (path copyFrom: 1 to: i - 1)! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
/ childName
	^ P9File named: (path = '/' ifTrue: ['/', childName] ifFalse: [path, '/', childName])! !

!P9File methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
exists
	^ [Plan9 primStat: (Plan9 toUtf8: path). true] on: P9Error do: [:e | false]! !

!P9File methodsFor: 'testing' stamp: 'hp9 12/1/2026'!
isDirectory
	^ [self stat isDirectory] on: P9Error do: [:e | false]! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
stat
	^ Plan9 stat: path! !

!P9File methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
entries
	^ Plan9 dirList: path! !

!P9File methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
contents
	^ Plan9 fromUtf8: self bytes! !

!P9File methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
bytes
	| f |
	f := P9Fd open: path mode: Plan9 OREAD.
	^ [f readAll] ensure: [f close]! !

!P9File methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
lines
	^ self contents lines! !

!P9File methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
contents: aString
	"Replace the file's contents (creating it, mode 0664, if need be)."
	| f |
	f := self exists
		ifTrue: [P9Fd open: path mode: Plan9 OWRITE + Plan9 OTRUNC]
		ifFalse: [P9Fd create: path mode: Plan9 OWRITE perm: 8r664].
	[f write: aString] ensure: [f close]! !

!P9File methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
append: aString
	"Append to the file, creating it (mode 0664) if need be."
	| f |
	f := self exists
		ifTrue: [P9Fd open: path mode: Plan9 OWRITE]
		ifFalse: [P9Fd create: path mode: Plan9 OWRITE perm: 8r664].
	[f seekEnd. f write: aString] ensure: [f close]! !

!P9File methodsFor: 'ctl files' stamp: 'hp9 12/1/2026'!
ctl: aString
	"Write one message, as to a ctl file (echo message >file)."
	| f |
	f := P9Fd open: path mode: Plan9 OWRITE.
	[f write: aString] ensure: [f close]! !

!P9File methodsFor: 'ctl files' stamp: 'hp9 12/1/2026'!
request: aString
	"Write a message and read the reply on the same fid, as /net/cs and clone files want."
	| f |
	f := P9Fd open: path mode: Plan9 ORDWR.
	^ [f write: aString. f seek: 0. Plan9 fromUtf8: (f read: 8192)] ensure: [f close]! !

!P9File methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
remove
	Plan9 remove: path! !

!P9File methodsFor: 'writing' stamp: 'hp9 12/1/2026'!
makeDirectory
	(P9Fd create: path mode: Plan9 OREAD perm: Plan9 DMDIR + 8r775) close! !

!P9File methodsFor: 'printing' stamp: 'hp9 12/1/2026'!
printOn: aStream
	aStream nextPutAll: 'P9File('; print: path; nextPut: $)! !

!P9AsyncReader class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
on: fd max: maxBytes
	^ self new startOn: fd max: maxBytes! !

!P9AsyncReader methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
startOn: anFd max: maxBytes
	"A proc in the VM reads anFd and signals semaphore after each read (Plan9Plugin)."
	fd := anFd.
	atEnd := false.
	semaphore := Semaphore new.
	index := Smalltalk registerExternalObject: semaphore.
	handle := Plan9 asyncStart: fd semaphore: index max: maxBytes! !

!P9AsyncReader methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
poll
	"The next read's bytes, #none if nothing has arrived, or nil at end of file."
	| r |
	atEnd ifTrue: [^ nil].
	r := Plan9 asyncNext: handle.
	r ifNil: [^ #none].
	r isInteger ifFalse: [^ r].
	self released.
	r < 0 ifTrue: [^ P9Error signal: Plan9 errstr].
	^ nil! !

!P9AsyncReader methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
next
	"The next read's bytes, or nil at end of file. Waits (this Smalltalk process only)."
	| r |
	[(r := self poll) == #none] whileTrue: [semaphore wait].
	^ r! !

!P9AsyncReader methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
nextTimeout: msecs
	"Like next, but answer #none after msecs with nothing read."
	| r |
	(r := self poll) == #none ifFalse: [^ r].
	semaphore waitTimeoutMSecs: msecs.
	^ self poll! !

!P9AsyncReader methodsFor: 'reading' stamp: 'hp9 12/1/2026'!
atEnd
	^ atEnd! !

!P9AsyncReader methodsFor: 'closing' stamp: 'hp9 12/1/2026'!
stop
	atEnd ifFalse: [
		[Plan9 asyncStop: handle] on: P9Error do: [:e | ].
		self released]! !

!P9AsyncReader methodsFor: 'private' stamp: 'hp9 12/1/2026'!
released
	atEnd := true.
	Smalltalk unregisterExternalObject: semaphore! !

!P9Command class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
command: aString
	^ self new setCommand: aString dir: nil! !

!P9Command class methodsFor: 'instance creation' stamp: 'hp9 12/1/2026'!
command: aString in: dirPath
	^ self new setCommand: aString dir: dirPath! !

!P9Command class methodsFor: 'running' stamp: 'hp9 12/1/2026'!
run: aString
	"Run aString with rc; answer its output."
	| out |
	out := WriteStream on: String new.
	(self command: aString) start; do: [:text | out nextPutAll: text].
	^ out contents! !

!P9Command methodsFor: 'initialization' stamp: 'hp9 12/1/2026'!
setCommand: aString dir: dirPath
	command := aString.
	dir := dirPath! !

!P9Command methodsFor: 'running' stamp: 'hp9 12/1/2026'!
start
	"rc -c command, its stdin a pipe (closed: no input), stdout and stderr read asynchronously."
	| r |
	r := Plan9 primSpawn: (Plan9 toUtf8: command) in: (dir ifNotNil: [Plan9 toUtf8: dir]).
	pid := r at: 1.
	stdin := r at: 2.
	stdout := r at: 3.
	Plan9 close: stdin.
	stdin := nil.
	reader := P9AsyncReader on: stdout max: 8192! !

!P9Command methodsFor: 'running' stamp: 'hp9 12/1/2026'!
do: aBlock
	"Pass each piece of output (a String) to aBlock until the command's output ends."
	| bytes |
	[[(bytes := reader next) notNil] whileTrue: [aBlock value: (Plan9 fromUtf8: bytes)]]
		ensure: [self closeOutput]! !

!P9Command methodsFor: 'running' stamp: 'hp9 12/1/2026'!
poll
	"Output since the last poll (a String, possibly empty), or nil once the output has ended."
	| out bytes |
	reader ifNil: [^ nil].
	out := WriteStream on: String new.
	[bytes := reader poll.
	 bytes notNil and: [bytes ~~ #none]] whileTrue: [out nextPutAll: (Plan9 fromUtf8: bytes)].
	bytes ifNil: [
		self closeOutput.
		^ out contents isEmpty ifTrue: [nil] ifFalse: [out contents]].
	^ out contents! !

!P9Command methodsFor: 'running' stamp: 'hp9 12/1/2026'!
kill
	"Kill the command and everything it started (its note group)."
	pid ifNotNil: [[Plan9 postnote: 'kill' to: pid group: true] on: P9Error do: [:e | ]].
	self closeOutput! !

!P9Command methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
pid
	^ pid! !

!P9Command methodsFor: 'accessing' stamp: 'hp9 12/1/2026'!
command
	^ command! !

!P9Command methodsFor: 'private' stamp: 'hp9 12/1/2026'!
closeOutput
	reader ifNotNil: [reader stop. reader := nil].
	stdout ifNotNil: [[Plan9 close: stdout] on: P9Error do: [:e | ]. stdout := nil]! !
