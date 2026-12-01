"Load the Plan9 packages from /work for the tests (scripts/test-squeak.mjs). A file-in error is
logged to /work/o/load.log as a FAIL line and the VM quits: headless, a debugger would hang."
| log |
log := [:s | | f | f := FileStream fileNamed: '/work/o/load.log'. f setToEnd; nextPutAll: s; nextPut: Character lf; close].
#('Plan9-Core' 'Plan9-Squeakfs' 'Plan9-Apps' 'Plan9-Sketchbook') do: [:n | | path |
	path := '/work/', n, '.st'.
	(FileDirectory default fileExists: path) ifTrue: [
		[(FileStream readOnlyFileNamed: path) fileIn]
			on: SyntaxErrorNotification, Error
			do: [:e |
				log value: 'FAIL load ', n, ': ', e class name, ' ', e messageText asString.
				Smalltalk quitPrimitive].
		log value: 'PASS load ', n]].
!
