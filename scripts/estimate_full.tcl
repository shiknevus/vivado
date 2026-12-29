# Internal timing experiment only. Open the synthesized project and let
# Vivado temporarily place unassigned I/Os in memory. Never save locations,
# checkpoint this design, relax UCIO/NSTD, create a BIT or program a target.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
set_param general.maxThreads 6
set targets {A5 A3 A4}
if {$argc} {set targets $argv}
foreach board $targets {
    set dir [expr {$board eq "A4" ? $yroot : [file join $yroot $board]}]
    set rpt [file join $yroot reports estimate $board]
    file mkdir $rpt
    open_project [file join $dir $yname($board).xpr]
    if {![string match {*Complete*} [get_property STATUS [get_runs synth_1]]]} {
        error "Run synth.tcl before estimate_full.tcl"
    }
    if {[get_property NEEDS_REFRESH [get_runs synth_1]]} {error "Synthesis is stale for $board"}
    open_run synth_1
    set f [open [file join $rpt NOTICE.txt] w]
    puts $f "Temporary auto-placed I/O for timing estimation only. NOT a pinout or board timing sign-off."
    puts $f "See ../../synth/$board/pins.tsv for unresolved assignments."
    close $f
    opt_design
    place_design
    route_design
    report_timing_summary -max_paths 10 -report_unconstrained -file [file join $rpt timing.rpt]
    report_utilization -file [file join $rpt utilization.rpt]
    report_route_status -file [file join $rpt route_status.rpt]
    report_clock_interaction -file [file join $rpt clocks.rpt]
    report_exceptions -file [file join $rpt exceptions.rpt]
    report_cdc -details -file [file join $rpt cdc.rpt]
    if {$board eq "A3"} {
        report_clocks -file [file join $rpt spi_clocks.rpt]
        foreach delay {max min} {
            report_timing -from [get_ports spi_miso] -delay_type $delay -path_type full_clock_expanded -nworst 10 -max_paths 10 -file [file join $rpt miso_$delay.rpt]
        }
    }
    report_drc -checks [get_drc_checks {UCIO-1 NSTD-1}] -file [file join $rpt unresolved_io.rpt]
    set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
    set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
    puts "Y044_ESTIMATE board=$board setup=$setup hold=$hold"
    close_design
    close_project
}
