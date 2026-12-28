# Out-of-context post-route timing of the programmable logic only.
# No pads assigned, no guessed package locations, no bitstream generation.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
set_param general.maxThreads 6
set targets {A5 A3 A4}
if {$argc} {set targets $argv}
foreach board $targets {
    set rpt [file join $yroot reports routed $board]
    file mkdir $rpt
    create_project -in_memory -part $ypart($board)
    set top $ytop($board)
    if {$board eq "A4"} {set top y044_pl}
    foreach f [source_paths $yfiles($board)] {
        if {[file tail $f] ne "y044_a4.sv"} {read_verilog -sv $f}
    }
    synth_design -top $top -mode out_of_context -part $ypart($board)
    if {$board eq "A4"} {
        create_clock -period 10.000 -name ctrl100 [get_ports ctrl_clk]
        create_clock -period 5.000 -name adc200 [get_ports fast_clk]
        set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports ctrl_clk]
        set_property HD.CLK_SRC BUFGCTRL_X0Y1 [get_ports fast_clk]
        set_property HD.CLK_SRC BUFGCTRL_X0Y2 [get_ports lan2_clk]
    } elseif {$board eq "A5"} {
        set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports clk_100]
    } else {
        set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports clk_200]
    }
    if {$board eq "A3"} {
        # Package properties are only for the full project.
        create_clock -period 5.000 -name sample200 [get_ports clk_200]
    } else { read_xdc [file join $yroot constraints $board.xdc] }
    opt_design
    place_design
    route_design
    report_timing_summary -max_paths 10 -report_unconstrained -file [file join $rpt timing.rpt]
    report_utilization -file [file join $rpt utilization.rpt]
    report_route_status -file [file join $rpt route_status.rpt]
    report_clock_interaction -file [file join $rpt clocks.rpt]
    report_exceptions -file [file join $rpt exceptions.rpt]
    report_cdc -details -file [file join $rpt cdc.rpt]
    write_checkpoint -force [file join [pwd] ${top}_logic.dcp]
    set setup [get_property SLACK [get_timing_paths -delay_type max -max_paths 1]]
    set hold [get_property SLACK [get_timing_paths -delay_type min -max_paths 1]]
    puts "Y044_ROUTED board=$board setup=$setup hold=$hold"
    if {$setup<0.0 || $hold<0.0} {error "Timing violation: $board"}
    close_project
}
