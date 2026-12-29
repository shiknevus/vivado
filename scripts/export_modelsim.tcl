# Generate Vivado's ModelSim launch scripts without starting a simulator.
source [file join [file dirname [file normalize [info script]]] project_files.tcl]
source [file join $yroot scripts modelsim_options.tcl]
foreach board {A4 A5 A3} {
    set dir [expr {$board eq "A4" ? $yroot : [file join $yroot $board]}]
    open_project [file join $dir $yname($board).xpr]
    if {[get_property TARGET_SIMULATOR [current_project]] ne "ModelSim"} {error "Wrong simulator"}
    y044_modelsim_options $board
    launch_simulation -scripts_only -simset sim_1 -mode behavioral
    puts "Y044_MODELSIM_SCRIPTS $board"
    close_project
}
