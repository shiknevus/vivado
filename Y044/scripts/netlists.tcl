# Export post-route *functional* netlists only, from existing PL-only DCPs.
# Argument is the folder where route_logic.tcl wrote the requested DCPs,
# followed by board names. Never creates a programming file.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
set path [pwd]
set targets {A4 A5 A3}
if {$argc>=1} {set path [file normalize [lindex $argv 0]]}
if {$argc>=2} {set targets [lrange $argv 1 end]}
file mkdir [file join $yroot build netlists]
foreach board $targets {
    set top $ytop($board)
    if {$board eq "A4"} {set top y044_pl}
    open_checkpoint [file join $path ${top}_logic.dcp]
    set rpt [file join $yroot reports routed $board]
    set out [open [file join $rpt synchronizers.tsv] w]
    puts $out "cell\tprimitive\tasync_reg"
    foreach c [lsort -dictionary [get_cells -hier -filter {ASYNC_REG == TRUE}]] {
        puts $out "$c\t[get_property REF_NAME $c]\t[get_property ASYNC_REG $c]"
    }
    close $out
    if {$board eq "A4"} {
        set from [get_cells -hier -filter {NAME =~ *u_cdc/held_reg* && IS_SEQUENTIAL}]
        set to [get_cells -hier -filter {NAME =~ *u_cdc/data_reg* && IS_SEQUENTIAL}]
        set paths [get_timing_paths -delay_type max -max_paths 220 -from $from -to $to]
        puts "Y044_HELD_BUS sources=[llength $from] destinations=[llength $to] paths=[llength $paths]"
        if {[llength $paths]!=211} {error "Check bundled data path constraints"}
        report_timing -from $from -to $to -delay_type max -max_paths 211 -path_type summary -file [file join $rpt held_bus.rpt]
    }
    set dest [file join $yroot build netlists $board.v]
    write_verilog -mode funcsim -prefix Y${board}_ -force $dest
    puts "Y044_SIM_NETLIST $dest"
    close_project
}
