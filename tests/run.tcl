#!/usr/bin/env wish
# Tests of the fork: xvfb-run -a wish tests/run.tcl
set here [file dirname [file normalize [info script]]]
set testdir [file join [expr {[info exists env(TMPDIR)] ? $env(TMPDIR) : "/tmp/claude"}] tkdiff-tests-[pid]]
file mkdir $testdir/home
set env(HOME) $testdir/home
set ::failures 0
set ::count 0

proc write {path bytes} { set f [open $path wb]; puts -nonewline $f $bytes; close $f }
proc read_ {path} { set f [open $path rb]; set d [read $f]; close $f; return $d }
proc check {what got want} {
    incr ::count
    if {$got ne $want} {
        incr ::failures
        puts "FAIL $what\n  got:  [list $got]\n  want: [list $want]"
    }
}
proc bgerror {message} { puts "FAIL background error: $::errorInfo"; incr ::failures }

write $testdir/l.txt "a\nb\n"
write $testdir/r.txt "a\nb\n"
set argv [list $testdir/l.txt $testdir/r.txt]
set argc 2
source $here/../tkdiff
wm geometry . 100x35
rename tk_messageBox {}
proc tk_messageBox {args} { lappend ::boxes $args; return yes }

proc settle {} { after 250 {set ::settled 1}; vwait ::settled; update }
# Compare two new contents, dropping what the previous case left unsaved
proc load {left right} {
    global testdir fk
    after cancel $fk(rediffId)
    set fk(rediffId) {}
    array unset fk stale,*
    array unset fk dirty,*
    wm geometry . 100x35
    set fk(undo) {}
    set fk(redo) {}
    write $testdir/l.txt $left
    write $testdir/r.txt $right
    do-diff
    update-display
    settle
}
proc L {} { return $::w(LeftText) }
proc R {} { return $::w(RightText) }
proc aligned {} {
    set l $::w(LeftText)_
    set r $::w(RightText)_
    $l sync; $r sync
    set last [expr {min([file rootname [$l index end-1c]], [file rootname [$r index end-1c]])}]
    for {set i 2} {$i <= $last} {incr i} {
        set a [$l count -ypixels 1.0 $i.0]
        set b [$r count -ypixels 1.0 $i.0]
        if {$a != $b} { return "line $i: $a vs $b" }
    }
    return yes
}

# --- The widgets hold the files, padding apart ---------------------------
foreach {name left right} {
    added-first   "b\nc\n"      "a\nb\nc\n"
    removed-first "a\nb\nc\n"   "b\nc\n"
    added-last    "a\n"         "a\nb\nc\n"
    no-newline    "a\nb"        "a\nc\nd"
    empty-left    ""            "a\nb\n"
    crlf          "a\r\nb\r\n"  "a\r\nc\r\n"
    utf8          "é à\nx\n"    "é è\nx\ny\n"
} {
    set left [subst -nocommands -novariables $left]
    set right [subst -nocommands -novariables $right]
    set eleft [encoding convertto utf-8 $left]
    set eright [encoding convertto utf-8 $right]
    load $eleft $eright
    foreach {side path} [list Left $testdir/l.txt Right $testdir/r.txt] bytes [list $eleft $eright] {} 
    check "$name: left unchanged" [fk-bytes $testdir/l.txt] $eleft
    check "$name: right unchanged" [fk-bytes $testdir/r.txt] $eright
    set text [string map [list \r\n \n] $left]
    if {$text ne "" && [string index $text end] ne "\n"} { append text \n }
    check "$name: left widget text" [fk-real Left] $text
    check "$name: aligned" [aligned] yes
}

# --- Latin-1 stays Latin-1 ------------------------------------------------
load "caf\xe9\nx\n" "caf\xe9\ny\n"
[L] insert 2.0 "é"
fk-save
check "latin-1 saved as latin-1" [read_ $testdir/l.txt] "caf\xe9\n\xe9x\n"
check "untouched side not rewritten" [read_ $testdir/r.txt] "caf\xe9\ny\n"

# --- Typing ---------------------------------------------------------------
load "one\ntwo" "one\n2\n"
[L] insert 1.end "!"
check "typed text" [fk-real Left] "one!\ntwo\n"
check "marked modified" [fk-dirty-paths] [list $testdir/l.txt]
settle; settle; settle
check "compared again" $g(count) 1
check "disk untouched before save" [read_ $testdir/l.txt] "one\ntwo"
fk-save
check "saved without adding a newline" [read_ $testdir/l.txt] "one!\ntwo"
check "clean after save" [fk-dirty-paths] {}

# Typing on a padding line makes a new line
load "a\nd\n" "a\nb\nc\nd\n"
[L] mark set insert 3.0
[L] insert insert "N"
check "typed on padding" [fk-real Left] "a\nN\nd\n"
check "cursor stays on the new line" [[L] get "insert linestart" insert] "N"
[L] insert insert "M"
check "goes on typing there" [fk-real Left] "a\nNM\nd\n"

# Backspace after padding joins the previous real line
load "a\nd\n" "a\nb\nc\nd\n"
[L] mark set insert 4.0
[L] delete insert-1c
check "backspace across padding" [fk-real Left] "ad\n"

# Deleting a selection leaves the padding alone
load "a\nd\ne\n" "a\nb\nc\nd\ne\n"
[L] delete 1.0 5.0
check "selection deleted" [fk-real Left] "e\n"

# A letter which is a shortcut elsewhere is typed
load "xx\n" "yy\n"
focus -force [L]
update
[L] mark set insert 1.0
set typed ""
foreach key [split abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ""] {
    event generate [L] <KeyPress> -keysym $key -when now
    append typed $key
}
update
check "every letter and digit is typed" [fk-real Left] "${typed}xx\n"
check "no key opens a window" [lsearch -all -inline [winfo children .] .editor*] {}
load "xx\n" "yy\n"
[L] mark set insert 1.0
foreach key {n p q 1} { event generate [L] <KeyPress> -keysym $key -when now }
update
event generate [L] <KeyPress> -keysym Return -when now
update
check "Return inserts a line" [fk-real Left] "npq1\nxx\n"

# --- Clipboard -------------------------------------------------------------
load "a\nd\n" "a\nb\nc\nd\n"
focus -force [L]
[L] tag add sel 1.0 5.0
event generate [L] <<Copy>>
check "copy leaves the padding out" [clipboard get] "a\nd\n"
event generate [L] <<Cut>>
update
check "cut" [fk-real Left] ""
[L] mark set insert 1.0
event generate [L] <<Paste>>
update
check "paste" [fk-real Left] "a\nd\n"

# --- Undo -----------------------------------------------------------------
load "a\nb\n" "a\nc\n"
[L] insert 1.0 "first "
settle; settle; settle
fk-undo
check "undo" [fk-real Left] "a\nb\n"
check "undo back to saved is clean" [fk-dirty-paths] {}
fk-undo redo undo
check "redo" [fk-real Left] "first a\nb\n"

# --- Merging --------------------------------------------------------------
foreach {name left right} {
    change       "1\nx\n3\n"    "1\ny\n3\n"
    add-first    "b\nc\n"       "a\nb\nc\n"
    del-first    "a\nb\nc\n"    "b\nc\n"
    add-last     "a\n"          "a\nb\n"
    del-last     "a\nb\n"       "a\n"
    empty        ""             "a\nb\n"
    uneven       "1\nx\n3\n"    "1\ny\nz\nw\n3\n"
} {
    set left [subst -nocommands -novariables $left]
    set right [subst -nocommands -novariables $right]
    foreach {from to expected} [list Left Right $left Right Left $right] {
        load $left $right
        set ::boxes {}
        fk-merge [lindex $g(diff) 0] $from
        settle
        check "merge $name $from>$to" [fk-real $to] $expected
        check "merge $name $from>$to leaves no difference" $g(count) 0
        check "merge $name $from>$to shows no dialog" $::boxes {}
        fk-undo
        check "merge $name $from>$to undone" [list [fk-real Left] [fk-real Right]] [list $left $right]
    }
}

# Merging one difference of several leaves the others, and the view in place
set left ""; set right ""
for {set i 1} {$i <= 200} {incr i} {
    append left "line $i\n"
    append right [expr {$i in {20 100 150} ? "other $i\n" : "line $i\n"}]
}
load $left $right
[L] yview 90.0
settle
set top [[L] index @0,0]
fk-merge [lindex $g(diff) 1] Left
settle
check "one of three merged" $g(count) 2
check "view stays" [[L] index @0,0] $top

# --- Arrows ---------------------------------------------------------------
load "a\nx\nb\n" "a\nb\ny\n"
set c $w(client).fkgutter
check "arrow only where there is text to send" \
    [list [llength [$c find withtag fromLeft]] [llength [$c find withtag fromRight]]] {1 1}

# --- Word wrap ------------------------------------------------------------
set long [string repeat "a rather long paragraph of prose " 30]
set left "title\n$long\nshort\n$long$long\nend\n"
set right "title\nshort\nshort\n$long\nadded $long\nend\n"
load $left $right
check "wrapping is on" [[L] cget -wrap] word
check "lines are aligned" [aligned] yes
wm geometry . 70x35
settle; settle
check "aligned after resize" [aligned] yes
set opts(fkWrap) 0
fk-toggle-wrap
settle
check "wrap off" [[L] cget -wrap] none
check "aligned without wrap" [aligned] yes
set opts(fkWrap) 1
fk-toggle-wrap
settle
check "aligned with wrap again" [aligned] yes

# --- A large file -----------------------------------------------------------
set left ""; set right ""
for {set i 1} {$i <= 5000} {incr i} {
    append left "line $i [string repeat word\  [expr {$i % 40}]]\n"
    append right "line $i [string repeat word\  [expr {$i % 40 + ($i % 500 == 0)}]]\n"
}
load $left $right
set t [time fk-refresh]
puts "align 5000 lines: [expr {[lindex $t 0] / 1000}] ms"
set t [time fk-rediff]
puts "compare again 5000 lines: [expr {[lindex $t 0] / 1000}] ms"
check "large file aligned" [aligned] yes

# --- Final newline ----------------------------------------------------------
foreach {name left right} {
    nl-only     "a\nb"    "a\nb\n"
    nl-and-line "a\nb"    "a\nb\nc\n"
    nl-added    "a\n"     "a\nb"
} {
    set left [subst -nocommands -novariables $left]
    set right [subst -nocommands -novariables $right]
    foreach {from to source target} [list Left Right l r Right Left r l] {
        load $left $right
        fk-merge [lindex $g(diff) 0] $from
        settle
        check "$name $from>$to: no difference left" $g(count) 0
        fk-save
        check "$name $from>$to: same bytes" [read_ $testdir/$target.txt] [read_ $testdir/$source.txt]
        fk-undo
        fk-save
        check "$name $from>$to: undone" [list [read_ $testdir/l.txt] [read_ $testdir/r.txt]] [list $left $right]
    }
}

# --- Temporary files do not pile up -----------------------------------------
load "a\n" "b\n"
set before [llength $g(tempfiles)]
for {set i 0} {$i < 5} {incr i} { [L] insert 1.0 x; fk-rediff }
check "one temporary file per side" [expr {[llength $g(tempfiles)] - $before <= 2}] 1

# --- Both panes follow the cursor ---------------------------------------------
set text ""
for {set i 1} {$i <= 200} {incr i} { append text "line $i\n" }
load $text "other\n$text"
focus -force [L]
update
[L] mark set insert 1.0
for {set i 0} {$i < 60} {incr i} { event generate [L] <KeyPress> -keysym Down -when now; update }
settle
check "the window has a normal size" [expr {[winfo height [L]] < 800}] 1
check "cursor scrolled the left pane" [expr {[lindex [[L] yview] 0] > 0}] 1
check "right pane follows" [[R] index @0,0] [[L] index @0,0]

# --- Characters outside the basic plane ---------------------------------------
set bytes [encoding convertto utf-8 "caf\u00e9 "]\xf0\x9f\x98\x80\n
load $bytes "x\n"
[L] insert 1.0 "\u00e9"
fk-save
check "emoji kept, typed e-acute in UTF-8" [read_ $testdir/l.txt] \xc3\xa9$bytes

# --- Tab is a character ---------------------------------------------------------
load "a\n" "a\n"
focus -force [L]
update
[L] mark set insert 1.0
event generate [L] <KeyPress> -keysym Tab -when now
update
check "Tab is inserted" [fk-real Left] "\ta\n"
check "focus stays" [focus] [L]

# --- Preferences, navigation on wrapped paragraphs ------------------------------
set long [string repeat "a rather long paragraph of prose " 30]
load "one\n$long\ntwo\n$long\n" "1\n$long\ntwo\n$long$long\n"
prefapply
settle; settle
check "wrap survives Apply" [[L] cget -wrap] word
check "aligned after Apply" [aligned] yes
move 1
settle
check "aligned after next difference" [aligned] yes

# --- Long prose: time of the work done while typing ------------------------------
set para [string repeat "mot plus long " 29]
set left ""; set right ""
for {set i 1} {$i <= 1200} {incr i} {
    append left "$i $para\n"
    append right "$i $para[expr {$i % 100 ? "" : " fin"}]\n"
}
load $left $right
puts "1200 paragraphs, full alignment: [expr {[lindex [time fk-refresh] 0] / 1000}] ms"
puts "1200 paragraphs, compare again: [expr {[lindex [time fk-rediff] 0] / 1000}] ms"
[L] mark set insert 1.5
puts "1200 paragraphs, one keystroke: [expr {[lindex [time {[L] insert insert z; update}] 0] / 1000}] ms"

# --- Tooltips stay readable with a dark desktop theme -------------------------
set normal $w(fgnd)
set w(fgnd) white
iTT_PopUp . "Move to Last Diff region"
check "tooltip text is dark" [.tooltips_wind.l cget -foreground] black
iTT_PopDown
set w(fgnd) $normal

# --- Leaving with changes asks first ---------------------------------------
load "a\n" "a\n"
[L] insert 1.0 z
set ::boxes {}
rename tk_messageBox {}
proc tk_messageBox {args} { lappend ::boxes $args; return cancel }
do-exit
check "cancel keeps the program open" [llength $::boxes] 1

puts "$::count checks, $::failures failed"
file delete -force $testdir
exit [expr {$::failures > 0}]
