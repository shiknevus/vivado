# Xilinx SDK 2018.3 (xsct). Builds locally, never connects to a target.
set root [file dirname [file dirname [file normalize [info script]]]]
set hdf [file join $root hw Y044.hdf]
set work [file join $root build sdk]
if {$argc>0} {set hdf [file normalize [lindex $argv 0]]}
if {$argc>1} {set work [file normalize [lindex $argv 1]]}
if {![file isfile $hdf]} {error "Missing hardware handoff $hdf"}
if {[file exists [file join $work hw]]} {error "Use a fresh workspace, old SDK workspace preserved"}
setws $work
createhw -name hw -hwspec $hdf
createbsp -name y044_bsp -hwproject hw -proc ps7_cortexa9_0 -os standalone
setlib -bsp y044_bsp -lib lwip202
regenbsp -bsp y044_bsp
createapp -name y044_net -hwproject hw -bsp y044_bsp -proc ps7_cortexa9_0 -os standalone -lang C -app {Empty Application}
importsources -name y044_net -path [file join $root sw firmware]
projects -build -type bsp -name y044_bsp
set bsplib [file join $work y044_bsp ps7_cortexa9_0 lib]
foreach name {libxil.a liblwip4.a} {
    if {![file isfile [file join $bsplib $name]]} {puts stderr "Missing BSP library $name"; exit 1}
}
projects -build -type app -name y044_net
set elf [file join $work y044_net Debug y044_net.elf]
if {![file isfile $elf]} {puts stderr "No ELF produced. Review the compiler log."; exit 1}
puts "Y044_SDK_ELF $elf [file size $elf]"
exit
