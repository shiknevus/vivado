# Net labels from J1/J2, schematic Schematic9 p.1. Matching labels do not establish the fitted device.
set root [file dirname [file dirname [file normalize [info script]]]]
file mkdir [file join $root reports]
set fp [open [file join $root reports a3_pin_labels.txt] w]
set pinmap {U22 L2N W16 L14P V13 L20P AA17 L17P AB14 L24P W18 L13N AB19 L10P H20 L19N C18 L11N F18 L5P B21 L18P F19 L20N D16 L2P E19 L21P Y21 L9N C15 L7P B16 L8P Y18 L12P C20 L14N C22 L16N A16 L9P G17 L6P E20 L21N B17 L8N D22 L16P D17 L2N B15 L7N A17 L9N B22 L18N D20 L14P F17 L6N E18 L5N G19 L20P C17 L11P H19 L19P AB16 L18N F16 L1P Y14 L22P G16 L4N D15 L3N G15 L4P E16 L1N D18 L12P E15 L3P C19 L12N V15 L19N V14 L19P AA22 L7P Y19 L11P V22 L3P AA21 L8P AA13 L23N AA16 L18P AA14 L22N AA18 L12N T22 L2P Y16 L14N W13 L20N Y20 L9P AB17 L17N AB15 L24N W17 L13P AB20 L10N AB22 L7N AA19 L11N W22 L3N AB21 L8N Y13 L23P}
foreach dev {xc7z020clg484-2 xc7z014sclg484-1} {
 if {[llength [get_parts -quiet $dev]]==0} {continue}
 create_project -in_memory -part $dev
 set_property design_mode PinPlanning [current_fileset]
 open_io_design
 set hits 0
 foreach {p lbl} $pinmap {
    set pin [get_package_pins -quiet $p]
    if {![llength $pin]} {continue}
    set f [get_property PIN_FUNC $pin]
    if {[string match "IO_${lbl}_*" $f]} {incr hits} else {puts "Mismatch $dev $p $lbl $f"}
    if {$p in {E19 F19 C18 G17 F18 AA19}} {puts "$p $f"; puts $fp "$p $f"}
 }
 puts "Matched $hits out of [expr {[llength $pinmap]/2}] on $dev"
 puts $fp "Matched $hits out of [expr {[llength $pinmap]/2}] on $dev"
 close_project
}
close $fp
exit
