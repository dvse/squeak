"Plan9-Core: Plan 9 from Smalltalk, through files and namespaces only (HyperPlan9, dvse/squeak
branch hyperplan9). Plan9 holds the primitives of the VM's Plan9Plugin (Plan9/plugins/Plan9Plugin);
P9File, P9Fd and P9Dir are files, descriptors and stat records; P9AsyncReader reads without
blocking the image; P9Command runs rc. Strings cross into Plan 9 as UTF-8.

P9Wm is the window manager as the image sees it: pwm's files (/mnt/wm), else rio's own
(/dev/wm). It reads the theme, follows the events file (one Smalltalk process, woken by the VM:
nothing polls) and tells its dependents, in the UI process, what changed. P9Theme is a theme:
pwm's colour roles, parsed from the theme file or built in (acme, dark, rio). P9WmState is
pwm's state file parsed: its workspaces, frames (tiles, each a stack of tabs) and windows.
P9ClipboardInterpreter makes the snarf buffer Plan 9 text: UTF-8, lines ending in newline."!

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

Object subclass: #P9Theme
	instanceVariableNames: 'name roles'
	classVariableNames: 'Current'
	poolDictionaries: ''
	category: 'Plan9-Core'!

Model subclass: #P9Wm
	instanceVariableNames: 'dir process reader events pending label'
	classVariableNames: 'Default'
	poolDictionaries: ''
	category: 'Plan9-Core'!

Object subclass: #P9WmState
	instanceVariableNames: 'ws layout screen focusFrame focusWin workspaces frames windows barh'
	classVariableNames: ''
	poolDictionaries: ''
	category: 'Plan9-Core'!

UTF8ClipboardInterpreter subclass: #P9ClipboardInterpreter
	instanceVariableNames: ''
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

!Plan9 class methodsFor: 'environment' stamp: 'hp9 12/2/2026'!
headless
	"Was the VM started without a display (-headless, or $squeakheadless)? Then the window it
	runs in is somebody else's: not ours to label."
	| e a |
	e := self env: 'squeakheadless'.
	(e notNil and: [e notEmpty and: [e ~= '0']]) ifTrue: [^ true].
	1 to: 8 do: [:i |
		a := Smalltalk getSystemAttribute: i negated.
		a ifNil: [^ false].
		a = '-headless' ifTrue: [^ true]].
	^ false! !

!P9AsyncReader methodsFor: 'closing' stamp: 'hp9 12/2/2026'!
forget
	"The VM that was reading is gone (the image was saved, and has started again): give up
	the semaphore without asking the new VM to stop a read it never started."
	atEnd ifFalse: [self released]! !

!P9Theme class methodsFor: 'palettes' stamp: 'hp9 12/2/2026'!
palettes
	"pwm's themes (rio/wm.c), role by role, for when there is no window manager to ask."
	^ #(
		(acme (bg '6C8082') (bg2 '637678') (bg3 '758A8C') (barbg 'EAFFFF') (barhi '9EEEEE')
			(#'barhi_inact' 'CBEAEA') (barbord '88AAAA') (bartext '000000') (barmuted '425B5B')
			(actbord '55AAAA') (inactbord '8FB4B4') (tagbox '8888CC') (modbox '000099')
			(accent '448888') (winbg 'FFFFEA') (wintext '000000') (winhigh 'EEEE9E')
			(winbord '99994C'))
		(dark (bg '161D21') (bg2 '222D32') (bg3 '10161A') (barbg '1E292E') (barhi '2C5257')
			(#'barhi_inact' '29393E') (barbord '3F575C') (bartext 'EAF2F2') (barmuted '9AB0B2')
			(actbord '5FB2B2') (inactbord '4A6166') (tagbox '7C7CC6') (modbox 'A6C8FF')
			(accent '78CCCC') (winbg '192125') (wintext 'E4ECEC') (winhigh '345C66')
			(winbord '4A6368'))
		(rio (bg '777777') (bg2 '6E6E6E') (bg3 '808080') (barbg 'EFF5F5') (barhi '9EEEEE')
			(#'barhi_inact' 'D2E4E4') (barbord '7DA8A8') (bartext '000000') (barmuted '3A5252')
			(actbord '55AAAA') (inactbord '8FBDBD') (tagbox '55AAAA') (modbox '266B6B')
			(accent '3B7A7A') (winbg 'FFFFFF') (wintext '000000') (winhigh 'CCCCCC')
			(winbord '999999')))! !

!P9Theme class methodsFor: 'instance creation' stamp: 'hp9 12/2/2026'!
named: aName
	"The built-in theme of that name (acme, dark, rio); acme's colours under any other name."
	| spec t |
	spec := self palettes detect: [:p | p first = aName asSymbol] ifNone: [self palettes first].
	t := self new setName: aName asSymbol.
	spec allButFirst do: [:pair | t at: pair first putHex: pair last].
	^ t! !

!P9Theme class methodsFor: 'instance creation' stamp: 'hp9 12/2/2026'!
parse: aString
	"The theme a theme file describes (/mnt/wm/theme, /dev/wm/theme): a line `theme NAME',
	then lines `color ROLE RRGGBBAA'. A role the text leaves out keeps the named theme's
	colour, so an older window manager, or a shorter file, still gives a whole theme."
	| t name |
	name := #acme.
	aString lines do: [:line | | w |
		w := line substrings.
		(w size >= 2 and: [w first = 'theme']) ifTrue: [name := w second asSymbol]].
	t := self named: name.
	aString lines do: [:line | | w |
		w := line substrings.
		(w size >= 3 and: [w first = 'color']) ifTrue: [t at: w second asSymbol putHex: w third]].
	^ t! !

!P9Theme class methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
current
	"The theme Squeak is dressed in: the window manager's (P9Wm), acme's until it says."
	^ Current ifNil: [Current := self named: #acme]! !

!P9Theme class methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
current: aTheme
	Current := aTheme! !

!P9Theme methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
setName: aSymbol
	name := aSymbol.
	roles ifNil: [roles := IdentityDictionary new]! !

!P9Theme methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
name
	^ name! !

!P9Theme methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
roles
	^ roles! !

!P9Theme methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
at: role
	"The colour of a role (a Symbol, as the theme file names it); gray for one not known."
	^ roles at: role ifAbsent: [Color gray]! !

!P9Theme methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
at: role putHex: hex
	"RRGGBB, or RRGGBBAA (the alpha is not used: every role is opaque)."
	| v |
	hex size < 6 ifTrue: [^ self].
	((hex first: 6) allSatisfy: [:c | '0123456789abcdefABCDEF' includes: c]) ifFalse: [^ self].
	v := Integer readFrom: (hex first: 6) asUppercase base: 16.
	roles at: role put: (Color
		r: ((v bitShift: -16) bitAnd: 255)
		g: ((v bitShift: -8) bitAnd: 255)
		b: (v bitAnd: 255)
		range: 255)! !

!P9Theme methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
hex: role
	"RRGGBB, as the theme file writes it."
	| c |
	c := self at: role.
	^ String streamContents: [:st |
		{c red. c green. c blue} do: [:x |
			st nextPutAll: (((x * 255) rounded printStringBase: 16) padded: #left to: 2 with: $0)]]! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
bg
	"The desk."
	^ self at: #bg! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
bg2
	"The desk, its second shade."
	^ self at: #bg2! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
bg3
	"The desk, its third shade."
	^ self at: #bg3! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
barbg
	"The quiet plane of bars and tags."
	^ self at: #barbg! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
barhi
	"A lit slab: the frame or tab in front, a selection in a bar."
	^ self at: #barhi! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
barbord
	"The rule under a bar and between its parts."
	^ self at: #barbord! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
bartext
	"Text on a bar or a slab."
	^ self at: #bartext! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
barmuted
	"Quieter text on a bar."
	^ self at: #barmuted! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
actbord
	"The outline of the frame in front."
	^ self at: #actbord! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
inactbord
	"The outline of the others."
	^ self at: #inactbord! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
tagbox
	"The border of a tag box (acme's button)."
	^ self at: #tagbox! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
modbox
	"The core of a tag box whose text is modified."
	^ self at: #modbox! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
accent
	"The darkest hairline: a popup's outline."
	^ self at: #accent! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
winbg
	"Paper: a window's text ground."
	^ self at: #winbg! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
wintext
	"Text on paper."
	^ self at: #wintext! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
winhigh
	"A selection on paper."
	^ self at: #winhigh! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
winbord
	"A window's scroll trough and rules."
	^ self at: #winbord! !

!P9Theme methodsFor: 'roles' stamp: 'hp9 12/2/2026'!
barhiInact
	"An unlit slab: a frame or tab that is not in front."
	^ self at: #'barhi_inact'! !

!P9Theme methodsFor: 'derived' stamp: 'hp9 12/2/2026'!
isDark
	"Light text on dark paper?"
	^ self winbg luminance < 0.5! !

!P9Theme methodsFor: 'derived' stamp: 'hp9 12/2/2026'!
winmuted
	"Quieter text on paper: notes, hints, a list's detail."
	^ self wintext mixed: 0.58 with: self winbg! !

!P9Theme methodsFor: 'derived' stamp: 'hp9 12/2/2026'!
winrule
	"A hairline on paper: between panes, around a field."
	^ self winbord mixed: 0.55 with: self winbg! !

!P9Theme methodsFor: 'derived' stamp: 'hp9 12/2/2026'!
tone: aColor
	"aColor as an ink on this theme's paper: kept on light paper, lifted toward the text
	colour on dark, so a hue chosen against white still reads."
	self isDark ifFalse: [^ aColor].
	aColor luminance > 0.6 ifTrue: [^ aColor].
	^ (Color h: aColor hue s: (aColor saturation * 0.55) v: 0.92) mixed: 0.8 with: self wintext! !

!P9Theme methodsFor: 'comparing' stamp: 'hp9 12/2/2026'!
= other
	^ (other isKindOf: P9Theme) and: [name = other name and: [roles = other roles]]! !

!P9Theme methodsFor: 'comparing' stamp: 'hp9 12/2/2026'!
hash
	^ name hash! !

!P9Theme methodsFor: 'printing' stamp: 'hp9 12/2/2026'!
printOn: aStream
	aStream nextPutAll: 'P9Theme('; nextPutAll: name; nextPut: $)! !

!P9Wm class methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
default
	^ Default ifNil: [Default := self new]! !

!P9Wm class methodsFor: 'system startup' stamp: 'hp9 12/2/2026'!
startUp: resuming
	"A new session: find the window manager again (the files of the last session went with
	its VM), take its theme, follow its events."
	resuming ifFalse: [^ self].
	self default forget; attach.
	P9ClipboardInterpreter install! !

!P9Wm class methodsFor: 'system startup' stamp: 'hp9 12/2/2026'!
shutDown: quitting
	quitting ifTrue: [Default ifNotNil: [:w | w detach]]! !

!P9Wm methodsFor: 'initialization' stamp: 'hp9 12/2/2026'!
initialize
	super initialize.
	pending := #()! !

!P9Wm methodsFor: 'attaching' stamp: 'hp9 12/2/2026'!
attach
	"Find the window manager, make its theme the current one, follow its events."
	self attachTo: self locate! !

!P9Wm methodsFor: 'attaching' stamp: 'hp9 12/2/2026'!
attachTo: aDirectory
	"Follow the window manager whose files are in aDirectory (nil: none): pwm on /mnt/wm, rio
	on /dev/wm, or a stand-in (the tests: plain files named theme, state, ctl and events).
	If its theme is not the current one, the dependents hear of it."
	self detach.
	dir := aDirectory.
	self readTheme ifTrue: [WorldState addDeferredUIMessage: [self changed: #theme]].
	self follow! !

!P9Wm methodsFor: 'attaching' stamp: 'hp9 12/2/2026'!
locate
	"pwm's files: /mnt/wm, mounting /srv/pwm there if nobody has (run_squeak does). Else
	rio's own, which every rio window has: /dev/wm, the theme and its events. Else nil."
	(P9File named: '/mnt/wm/ctl') exists ifTrue: [^ '/mnt/wm'].
	((P9File named: '/srv/pwm') exists and: [(P9File named: '/mnt/wm') exists]) ifTrue: [
		[Plan9 mountSrv: 'pwm' onto: '/mnt/wm'] on: P9Error do: [:e | ].
		(P9File named: '/mnt/wm/ctl') exists ifTrue: [^ '/mnt/wm']].
	(P9File named: '/dev/wm/theme') exists ifTrue: [^ '/dev/wm'].
	^ nil! !

!P9Wm methodsFor: 'attaching' stamp: 'hp9 12/2/2026'!
detach
	"Stop following (the theme stays as it is)."
	| p |
	p := process.
	process := nil.
	p ifNotNil: [p terminate].
	self closeEvents! !

!P9Wm methodsFor: 'attaching' stamp: 'hp9 12/2/2026'!
forget
	"The image has started in a new VM: the reader and the file of the last session are
	gone, and their numbers may by now be somebody else's."
	| p |
	reader ifNotNil: [:r | reader := nil. r forget].
	events := nil.
	label := nil.
	p := process.
	process := nil.
	p ifNotNil: [p terminate]! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
dir
	"Where the window manager's files are (/mnt/wm, /dev/wm), or nil."
	^ dir! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
isPwm
	"pwm, with its state and ctl files? (Not rio alone, whose windows have only the theme
	and its events.)"
	^ dir notNil and: [dir ~= '/dev/wm']! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
isFollowing
	^ process notNil and: [process isTerminated not]! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
themeText
	dir ifNil: [^ nil].
	^ [(P9File named: dir, '/theme') contents] on: P9Error do: [:e | nil]! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
stateText
	"pwm's state file: its workspaces, frames and windows. nil without pwm."
	self isPwm ifFalse: [^ nil].
	^ [(P9File named: dir, '/state') contents] on: P9Error do: [:e | nil]! !

!P9Wm methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
readTheme
	"Make the window manager's theme the current one. Answer whether that changed it."
	| text new |
	text := self themeText.
	text ifNil: [^ false].
	new := P9Theme parse: text.
	new = P9Theme current ifTrue: [^ false].
	P9Theme current: new.
	^ true! !

!P9Wm methodsFor: 'commands' stamp: 'hp9 12/2/2026'!
ctl: aString
	"Write a command to the window manager's ctl file (echo command >/mnt/wm/ctl). Answer
	nil, or the error's text."
	dir ifNil: [^ 'no window manager'].
	^ [(P9File named: dir, '/ctl') ctl: aString. nil] on: P9Error do: [:e | e messageText]! !

!P9Wm methodsFor: 'commands' stamp: 'hp9 12/2/2026'!
label: aString
	"Name the window Squeak draws in (rio's /dev/label; pwm shows it on the window's tab).
	Written only when it changes, and never headless: that window is the shell's."
	aString = label ifTrue: [^ self].
	label := aString.
	Plan9 headless ifTrue: [^ self].
	[(P9File named: '/dev/label') ctl: aString] on: P9Error do: [:e | ]! !

!P9Wm methodsFor: 'commands' stamp: 'hp9 12/2/2026'!
label
	^ label! !

!P9Wm methodsFor: 'events' stamp: 'hp9 12/2/2026'!
follow
	"One Smalltalk process reads the events file. Each read waits on a semaphore the VM
	signals when it returns (P9AsyncReader): between events nothing runs."
	dir ifNil: [^ self].
	process := [self followEvents] forkAt: Processor userSchedulingPriority + 1.
	process name: 'P9Wm events' ! !

!P9Wm methodsFor: 'events' stamp: 'hp9 12/2/2026'!
followEvents
	| bytes |
	events := [P9Fd open: dir, '/events' mode: Plan9 OREAD] on: P9Error do: [:e | ^ self].
	[reader := P9AsyncReader on: events fd max: 4096.
	 [(bytes := [reader next] on: P9Error do: [:e | nil]) notNil]
		whileTrue: [self received: (Plan9 fromUtf8: bytes)]]
		ensure: [self closeEvents]! !

!P9Wm methodsFor: 'events' stamp: 'hp9 12/2/2026'!
closeEvents
	reader ifNotNil: [:r | reader := nil. r stop].
	events ifNotNil: [:f | events := nil. [f close] on: P9Error do: [:e | ]]! !

!P9Wm methodsFor: 'events' stamp: 'hp9 12/2/2026'!
received: aString
	"Lines of the events file: a sequence number, then `theme NAME', `state ...', `screen
	...', `mode ...', or `resync' (the reader fell behind, or has just opened the file: read
	everything again). Tell the dependents what changed: #theme, #state."
	| theme state |
	theme := state := false.
	aString lines do: [:line |
		((line includesSubString: 'theme') or: [line includesSubString: 'resync'])
			ifTrue: [theme := true].
		((line includesSubString: 'state') or: [(line includesSubString: 'resync')
			or: [(line includesSubString: 'screen') or: [line includesSubString: 'theme']]])
				ifTrue: [state := true]].
	theme ifTrue: [self announce: #theme].
	state ifTrue: [self announce: #state]! !

!P9Wm methodsFor: 'events' stamp: 'hp9 12/2/2026'!
announce: aspect
	"In the UI process (Morphic is changed only there), and once however many events came
	in the meantime. #theme is announced only if the theme read is not the current one."
	(pending includes: aspect) ifTrue: [^ self].
	pending := pending copyWith: aspect.
	WorldState addDeferredUIMessage: [
		pending := pending copyWithout: aspect.
		(aspect == #theme and: [self readTheme not]) ifFalse: [self changed: aspect]]! !

!P9ClipboardInterpreter class methodsFor: 'installing' stamp: 'hp9 12/2/2026'!
install
	"The snarf buffer is Plan 9 text. (Clipboard forgets its interpreter at every image
	start and takes the language's default again, so this is done at every start, after it.)"
	Clipboard default instVarNamed: 'interpreter' put: self new! !

!P9ClipboardInterpreter methodsFor: 'conversion' stamp: 'hp9 12/2/2026'!
toSystemClipboard: aString
	"To /dev/snarf: UTF-8, and Plan 9's newline where Squeak's text has a cr. (Squeak turns
	newlines into crs itself when it reads the snarf buffer.)"
	^ super toSystemClipboard: (Plan9 toPlan9Lines: aString asString)! !

!P9ClipboardInterpreter methodsFor: 'conversion' stamp: 'hp9 12/2/2026'!
fromSystemClipboard: aString
	"From /dev/snarf. Bytes that are not UTF-8 (a binary snarf) come through as they are."
	^ [super fromSystemClipboard: aString] on: Error do: [:e | aString]! !

!P9WmState class methodsFor: 'instance creation' stamp: 'hp9 12/2/2026'!
parse: aString
	"pwm's state (/mnt/wm/state), parsed. Its lines:
		ws N    layout NAME    barh PIXELS    screen x0 y0 x1 y1    focus frame=F win=W title=T
		workspace N NAME LAYOUT NFRAMES NWINDOWS CURRENT
		frame ID ws=N col=C row=R active=TAB ntabs=N float=B shade=B sticky=B full=B rect=x0,y0,x1,y1 max=B vis=B
		window ID ws=N frame=F tagged=B float=B hidden=B title=T
	A frame is a tile holding a stack of windows, its tabs; the tab that shows is the window
	of the frame that is not hidden."
	^ self new parse: aString! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
parse: aString
	ws := 1.
	focusFrame := focusWin := 0.
	workspaces := OrderedCollection new.
	frames := OrderedCollection new.
	windows := OrderedCollection new.
	aString lines do: [:line | | w |
		w := line substrings.
		w isEmpty ifFalse: [self parseLine: line words: w]]! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
parseLine: line words: w
	| kind f |
	kind := w first.
	(kind = 'ws' and: [w size >= 2]) ifTrue: [^ ws := self int: w second].
	(kind = 'layout' and: [w size >= 2]) ifTrue: [^ layout := w second].
	(kind = 'barh' and: [w size >= 2]) ifTrue: [^ barh := self int: w second].
	(kind = 'screen' and: [w size >= 5]) ifTrue: [
		^ screen := (self int: (w at: 2)) @ (self int: (w at: 3))
			corner: (self int: (w at: 4)) @ (self int: (w at: 5))].
	kind = 'focus' ifTrue: [
		f := self fields: line.
		focusFrame := self int: (f at: 'frame' ifAbsent: ['0']).
		^ focusWin := self int: (f at: 'win' ifAbsent: ['0'])].
	(kind = 'workspace' and: [w size >= 7]) ifTrue: [
		^ workspaces add: (Dictionary new
			at: #n put: (self int: (w at: 2));
			at: #name put: (w at: 3);
			at: #layout put: (w at: 4);
			at: #nframes put: (self int: (w at: 5));
			at: #nwins put: (self int: (w at: 6));
			at: #current put: (self int: (w at: 7)) ~= 0;
			yourself)].
	(kind = 'frame' and: [w size >= 2]) ifTrue: [^ frames add: (self item: line id: w second)].
	(kind = 'window' and: [w size >= 2]) ifTrue: [^ windows add: (self item: line id: w second)]! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
fields: line
	"The key=value words of a line, as strings. title= comes last and takes the rest of the
	line: a title may have spaces."
	| d i rest |
	d := Dictionary new.
	rest := line.
	i := line findString: ' title='.
	i > 0 ifTrue: [
		d at: 'title' put: (line copyFrom: i + 7 to: line size).
		rest := line copyFrom: 1 to: i - 1].
	rest substrings do: [:word | | eq |
		eq := word indexOf: $=.
		eq > 1 ifTrue: [d at: (word copyFrom: 1 to: eq - 1) put: (word copyFrom: eq + 1 to: word size)]].
	^ d! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
item: line id: idString
	"A frame or a window: its id and its fields, the numbers as numbers (so a flag is 0 or
	1), rect as a Rectangle, the title as it is."
	| d |
	d := Dictionary new.
	d at: #id put: (self int: idString).
	d at: #title put: ''.
	(self fields: line) keysAndValuesDo: [:k :v |
		d at: k asSymbol put: (k = 'title'
			ifTrue: [v]
			ifFalse: [k = 'rect' ifTrue: [self rect: v] ifFalse: [self int: v]])].
	^ d! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
int: aString
	^ aString asInteger ifNil: [0]! !

!P9WmState methodsFor: 'parsing' stamp: 'hp9 12/2/2026'!
rect: aString
	"x0,y0,x1,y1"
	| n |
	n := (aString subStrings: ',') collect: [:x | self int: x].
	n size = 4 ifFalse: [^ 0 @ 0 corner: 0 @ 0].
	^ (n at: 1) @ (n at: 2) corner: (n at: 3) @ (n at: 4)! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
ws
	"The workspace that shows."
	^ ws! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
layout
	"The layout of the workspace that shows: tile, htab, vtab, mono, float."
	^ layout! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
focusFrame
	"The id of the frame in front."
	^ focusFrame! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
focusWin
	"The id of the window that has the keyboard."
	^ focusWin! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
workspaces
	"Dictionaries: #n #name #layout #nframes #nwins #current."
	^ workspaces! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
frames
	"Dictionaries: #id #ws #col #row #active #ntabs #float #shade #sticky #full #rect #max #vis."
	^ frames! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
windows
	"Dictionaries: #id #ws #frame #tagged #float #hidden #title."
	^ windows! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
screen
	"The screen pwm lays out, bar included."
	^ screen ifNil: [0 @ 0 corner: 1024 @ 768]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
barh
	"The height of pwm's bar, across the top of the screen."
	^ barh ifNil: [0]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
framesOn: n
	"The frames of workspace n."
	^ frames select: [:f | (f at: #ws ifAbsent: [0]) = n]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
windowsIn: frameId
	"The windows of a frame: its tabs, in order."
	^ windows select: [:w | (w at: #frame ifAbsent: [0]) = frameId]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
shownIn: frameId
	"The window of a frame whose tab shows, or nil for an empty frame."
	| tabs |
	tabs := self windowsIn: frameId.
	^ tabs detect: [:w | (w at: #hidden ifAbsent: [0]) = 0] ifNone: [tabs isEmpty ifTrue: [nil] ifFalse: [tabs first]]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
window: id
	^ windows detect: [:w | (w at: #id) = id] ifNone: [nil]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
frame: id
	^ frames detect: [:f | (f at: #id) = id] ifNone: [nil]! !

!P9WmState methodsFor: 'accessing' stamp: 'hp9 12/2/2026'!
workspace: n
	^ workspaces detect: [:w | (w at: #n) = n] ifNone: [nil]! !

Smalltalk addToStartUpList: P9Wm.
Smalltalk addToShutDownList: P9Wm.
P9ClipboardInterpreter install!
