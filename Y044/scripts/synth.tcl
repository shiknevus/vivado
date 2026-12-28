# Batch synthesis only. No step creates or downloads a bitstream.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
set dest $yroot
if {$argc>=1} {set dest [file normalize [lindex $argv 0]]}
set targets {A5 A3 A4}
if {$argc>=2} {set targets [lrange $argv 1 end]}
foreach board $targets {
    set d [expr {$board eq "A4" ? $dest : [file join $dest $board]}]
    open_project [file join $d $yname($board).xpr]
    set rpt [file join $dest reports synth $board]
    file mkdir $rpt
    puts "CHECK $board top=[get_property TOP [get_filesets sources_1]] simulation=[get_property TARGET_SIMULATOR [current_project]]"
    if {[get_property TARGET_SIMULATOR [current_project]] ne "ModelSim"} {error "Unexpected simulator"}
    if {[get_property TOP [get_filesets sources_1]] ne $ytop($board)} {error "Unexpected top"}
    if {[get_property TOP [get_filesets sim_1]] ne $ysim($board)} {error "Unexpected simulation top"}
    update_compile_order -fileset sources_1
    if {[get_property STATUS [get_runs synth_1]] ne "Not started"} {reset_run synth_1}
    launch_runs synth_1 -jobs 4
    wait_on_run synth_1
    set state [get_property STATUS [get_runs synth_1]]
    puts "SYNTH $board $state"
    if {![string match {*Complete*} $state]} {error "$board did not synthesize"}
    open_run synth_1
    report_utilization -file [file join $rpt utilization.rpt]
    report_clocks -file [file join $rpt clocks.rpt]
    report_timing_summary -max_paths 5 -file [file join $rpt timing.rpt]
    report_exceptions -file [file join $rpt exceptions.rpt]
    report_cdc -details -file [file join $rpt cdc.rpt]
    # Report every PL pad. PS fixed MIO/DDR use the dedicated PS pins.
    set out [open [file join $rpt pins.tsv] w]
    puts $out "port\tdirection\tpackage_pin\tio_standard\tstate"
    set total 0
    set missing 0
    foreach p [lsort -dictionary [get_ports *]] {
        set name [get_property NAME $p]
        if {[regexp {^(DDR_|FIXED_IO_)} $name]} {continue}
        incr total
        set pin [get_property PACKAGE_PIN $p]
        set std [get_property IOSTANDARD $p]
        set state PROVISIONAL
        if {$pin eq "" || $std eq "" || $std eq "DEFAULT"} {
            incr missing
            set state UNRESOLVED
        }
        puts $out "$name\t[get_property DIRECTION $p]\t$pin\t$std\t$state"
    }
    close $out
    puts "Y044_IO $board total=$total unresolved=$missing"
    # Preserve primitive type and actual ASYNC_REG properties for CDC review.
    set out [open [file join $rpt synchronizers.tsv] w]
    puts $out "cell\tprimitive\tasync_reg"
    foreach c [lsort -dictionary [get_cells -hierarchical -filter {ASYNC_REG == TRUE}]] {
        puts $out "$c\t[get_property REF_NAME $c]\t[get_property ASYNC_REG $c]"
    }
    close $out
    report_compile_order -of_objects [get_filesets sources_1] -file [file join $rpt compile_order.rpt]
    close_project
}
