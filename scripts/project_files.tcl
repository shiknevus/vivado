# Source lists shared by project recreation and out-of-context timing checks.
set yroot [file dirname [file dirname [file normalize [info script]]]]
set ypart(A4) xc7z035ffg900-2
set ypart(A5) xc7z035ffg900-2
set ypart(A3) xc7z020clg484-2
set yname(A4) Y044
set yname(A5) Y044_A5
set yname(A3) Y044_A3
set ytop(A4) y044_a4
set ytop(A5) y044_a5
set ytop(A3) y044_a3
set ysim(A4) tb_control
set ysim(A5) tb_link
set ysim(A3) tb_optical
# One ordered manifest for Vivado and ModelSim. rtl -> sources_1,
# sim -> sim_1 only. Paths are relative to the project root.
foreach board {A4 A5 A3} {
    set yfiles($board) {}
    set ysimfiles($board) {}
}
set ch [open [file join $yroot rtl sources.csv] r]
if {[gets $ch] ne "path,A4,A5,A3,suite"} {error "Unexpected source manifest schema"}
set seen {}
while {[gets $ch row]>=0} {
    if {[string trim $row] eq ""} {continue}
    set fields [split $row ,]
    if {[llength $fields]!=5} {error "Invalid manifest row: $row"}
    lassign $fields rel a4 a5 a3 suite
    if {![regexp {^(rtl|sim)/[a-zA-Z0-9_/]+[.]sv$} $rel] ||
        ![file isfile [file join $yroot $rel]] || [lsearch -exact $seen $rel]!=-1} {
        error "Missing, invalid or duplicate source $rel"
    }
    lappend seen $rel
    foreach board {A4 A5 A3} role [list $a4 $a5 $a3] {
        switch -- $role {
            rtl {lappend yfiles($board) $rel}
            sim {lappend ysimfiles($board) $rel}
            -   {}
            default {error "Unknown assignment $role in $row"}
        }
    }
}
close $ch
proc source_paths {relative_files} {
    global yroot
    set paths {}
    foreach rel $relative_files { lappend paths [file join $yroot $rel] }
    return $paths
}
