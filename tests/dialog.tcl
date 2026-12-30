#!/usr/bin/env wish
# Files chosen in the "New Diff" window: xvfb-run -a wish tests/dialog.tcl
set here [file dirname [file normalize [info script]]]
set testdir [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp/claude"}] tkdiff-dialog-[pid]]
file mkdir "$testdir/home" "$testdir/my folder"
set env(HOME) $testdir/home
set ::failures 0
set ::errors {}
proc bgerror {message} { lappend ::errors $message }

set left "$testdir/my folder/letter v2 draft.md"
set right "$testdir/my folder/letter v3.md"
foreach {path text} [list $left "a\n" $right "b\n"] {
    set f [open $path w]; puts -nonewline $f $text; close $f
}

# What gets typed or pasted in the two fields
# Variants "args" and "relative" give the files on the command line instead
set variant [expr {[info exists env(VARIANT)] ? $env(VARIANT) : "plain"}]
switch $variant {
    plain  { set in1 $left ; set in2 $right }
    braces { set in1 "{$left}" ; set in2 "{$right}" }
    quotes { set in1 "'$left'" ; set in2 "\"$right\"" }
    args     { }
    relative { }
    brackets {
        file rename $left [set left "$testdir/my folder/note \[1\] {a}.md"]
        set in1 $left ; set in2 $right
    }
}

proc fill {} {
    if {![winfo exists .newDiff.fSpec.e1] || ![winfo ismapped .newDiff]} {
        after 200 fill
        return
    }
    foreach {entry value} [list .newDiff.fSpec.e1 $::in1 .newDiff.fSpec.e2 $::in2] {
        $entry delete 0 end
        $entry insert 0 $value
    }
    update
    .newDiff.buttons.ok invoke
}
if {$variant ni {args relative}} { after 500 fill }
after 20000 { puts "FAIL $::variant: timed out, $::errors"; exit 1 }

set argv {}
if {$variant eq "args"} { set argv [list $left $right] }
if {$variant eq "relative"} {
    cd $testdir
    set argv [list "my folder/[file tail $left]" "my folder/[file tail $right]"]
}
set argc [llength $argv]
# A file not found opens a warning, then the "New Diff" window
after 8000 { puts "FAIL $::variant: still waiting, windows: [winfo children .]"; exit 1 }
source $here/../tkdiff

after 1000 {set ::ready 1}
vwait ::ready
set got [list [fk-real Left] [fk-real Right]]
if {$got ne [list "a\n" "b\n"] || [llength $::errors]} {
    puts "FAIL $variant: got [list $got] errors [list $::errors]"
    set ::failures 1
} else {
    puts "ok $variant"
}
file delete -force $testdir
exit $::failures
