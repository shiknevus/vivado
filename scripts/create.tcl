# Vivado 2018.3. First creation in place or non-destructive rebuild into
# a new directory supplied with -tclargs. Existing XPRs are never overwritten.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
source [file join $yroot scripts modelsim_options.tcl]
set dest $yroot
if {$argc>=1} {set dest [file normalize [lindex $argv 0]]}
set targets {A4 A5 A3}
if {$argc>=2} {set targets [lrange $argv 1 end]}
foreach board $targets {
    set d [expr {$board eq "A4" ? $dest : [file join $dest $board]}]
    set project $yname($board)
    if {[file exists [file join $d $project.xpr]]} {
        error "Existing $project.xpr, use a new directory with -tclargs."
    }
    create_project $project $d -part $ypart($board)
    set_property target_language Verilog [current_project]
    set_property simulator_language Mixed [current_project]
    set_property target_simulator ModelSim [current_project]
    set compiled [file normalize [file join $yroot .. lib]]
    if {![file isfile [file join $compiled modelsim.ini]] && [file isfile D:/.vivadoprj/lib/modelsim.ini]} {
        set compiled D:/.vivadoprj/lib
    }
    if {[info exists ::env(Y044_MODELSIM_LIBS)]} {
        set compiled [file normalize $::env(Y044_MODELSIM_LIBS)]
    }
    if {[file isfile [file join $compiled modelsim.ini]]} {
        set_property compxlib.modelsim_compiled_library_dir $compiled [current_project]
    }
    set_property source_mgmt_mode All [current_project]
    set_property default_lib xil_defaultlib [current_project]
    add_files -norecurse [source_paths $yfiles($board)]
    set_property file_type SystemVerilog [get_files *.sv]
    if {$board eq "A4"} {
        source [file join $yroot scripts make_ps.tcl]
        # The BRAM boundary is driven directly by the testbench. Do not require
        # an encrypted PS model, the old project, or precompiled IP libraries.
        set_property used_in_simulation false [get_files */y044_ps.bd]
        set_property used_in_simulation false [get_files */y044_ps_wrapper.v]
        set_property used_in_simulation false [get_files */y044_a4.sv]
        file mkdir [file join $d hw]
        write_hwdef -force -file [file join $d hw Y044.hdf]
    }
    set_property top $ytop($board) [get_filesets sources_1]
    add_files -fileset constrs_1 -norecurse [file join $yroot constraints $board.xdc]
    add_files -fileset sim_1 -norecurse [source_paths $ysimfiles($board)]
    set_property top $ysim($board) [get_filesets sim_1]
    set_property top_auto_set 0 [get_filesets sim_1]
    y044_modelsim_options $board
    update_compile_order -fileset sources_1
    update_compile_order -fileset sim_1
    if {[get_property top [get_filesets sources_1]] ne $ytop($board) ||
        [get_property top [get_filesets sim_1]] ne $ysim($board)} {
        error "Top module changed for $board"
    }
    puts "Y044_PROJECT $board $project $ytop($board) [get_property target_simulator [current_project]]"
    close_project
}
