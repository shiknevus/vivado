# ModelSim 10.6d: launching an inner vsim from a .do with unrestricted +acc
# can report raw resolution units for $time. Keep only registers/nets/ports
# visible in vopt; this preserves waveform access and the 1 ns / 1 ps units.
proc y044_modelsim_options {board} {
    set fs [get_filesets sim_1]
    set_property modelsim.simulate.runtime all $fs
    set_property modelsim.elaborate.acc false $fs
    set opts {-t 1ps -voptargs=+acc=rnp}
    if {$board eq "A4"} {
        # Same search order as Vivado 2018.3's generated vlog command.
        append opts { -L axi_vip_v1_1_4 -L processing_system7_vip_v1_0_6}
    }
    set_property -dict [list modelsim.simulate.vsim.more_options $opts] $fs
}
