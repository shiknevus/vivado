# Check real on-disk projects, including Vivado's simulation compile order.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
foreach board {A4 A5 A3} {
    set dir [expr {$board eq "A4" ? $yroot : [file join $yroot $board]}]
    set rpt [file join $yroot reports synth $board]
    file mkdir $rpt
    open_project [file join $dir $yname($board).xpr]
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
    set sim [get_property TARGET_SIMULATOR [current_project]]
    set top [get_property TOP [get_filesets sources_1]]
    set bench [get_property TOP [get_filesets sim_1]]
    set run [get_property STATUS [get_runs synth_1]]
    if {$sim ne "ModelSim" || $top ne $ytop($board) || $bench ne $ysim($board) ||
        [get_property NEEDS_REFRESH [get_runs synth_1]] || ![string match {*Complete*} $run]} {
        error "Unexpected project configuration for $board. Synthesis status: $run"
    }
    report_compile_order -of_objects [get_filesets sim_1] -used_in simulation -file [file join $rpt simulation_order.rpt]
    report_compile_order -of_objects [get_filesets sources_1] -file [file join $rpt compile_order.rpt]
    foreach f [get_files -compile_order sources -used_in synthesis] {
        set local [string tolower [file normalize $f]]
        set here [string tolower "$yroot/"]
        if {[string first $here $local] == 0} {
            set local [string range $local [string length $here] end]
        }
        if {[regexp -nocase {(^|/)(test_y006|_work)/} $local]} {error "External dependency: $f"}
    }
    puts "Y044_INSPECT $board top=$top simulator=$sim simulation_top=$bench synthesis=$run"
    close_project
}
