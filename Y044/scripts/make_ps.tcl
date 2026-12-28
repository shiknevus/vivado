# Zynq PS integration for the A4 build target. Provisional until the 963 BOM
# and MIO/DDR table are signed off. No old PS checkpoint or board preset used.
create_bd_design y044_ps
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 ps
set_property -dict [list \
 CONFIG.PCW_USE_M_AXI_GP0 {1} \
 CONFIG.PCW_PRESET_BANK1_VOLTAGE {LVCMOS 1.8V} \
 CONFIG.PCW_EN_CLK0_PORT {1} CONFIG.PCW_EN_CLK1_PORT {1} \
 CONFIG.PCW_EN_RST0_PORT {1} CONFIG.PCW_EN_RST1_PORT {1} \
 CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100.000000} \
 CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {200.000000} \
 CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {1} CONFIG.PCW_ENET0_ENET0_IO {MIO 16 .. 27} \
 CONFIG.PCW_ENET0_GRP_MDIO_ENABLE {1} CONFIG.PCW_ENET0_GRP_MDIO_IO {MIO 52 .. 53} \
 CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} CONFIG.PCW_UART1_UART1_IO {MIO 48 .. 49} \
] [get_bd_cells ps]
foreach name {DDR FIXED_IO} {
 set intf [make_bd_intf_pins_external [get_bd_intf_pins ps/$name]]
 set_property name $name [get_bd_intf_ports ${name}_0]
}
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_protocol_converter:2.1 bridge
set_property -dict [list CONFIG.SI_PROTOCOL {AXI3} CONFIG.MI_PROTOCOL {AXI4LITE}] [get_bd_cells bridge]
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_bram_ctrl:4.1 regs
set_property -dict [list CONFIG.SINGLE_PORT_BRAM {1} CONFIG.PROTOCOL {AXI4LITE} CONFIG.DATA_WIDTH {32} CONFIG.READ_LATENCY {1}] [get_bd_cells regs]
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 resets
connect_bd_intf_net [get_bd_intf_pins ps/M_AXI_GP0] [get_bd_intf_pins bridge/S_AXI]
connect_bd_intf_net [get_bd_intf_pins bridge/M_AXI] [get_bd_intf_pins regs/S_AXI]
connect_bd_net [get_bd_pins ps/FCLK_CLK0] [get_bd_pins ps/M_AXI_GP0_ACLK] [get_bd_pins regs/s_axi_aclk] [get_bd_pins bridge/aclk] [get_bd_pins resets/slowest_sync_clk]
connect_bd_net [get_bd_pins ps/FCLK_RESET0_N] [get_bd_pins resets/ext_reset_in]
connect_bd_net [get_bd_pins resets/peripheral_aresetn] [get_bd_pins bridge/aresetn] [get_bd_pins regs/s_axi_aresetn]
foreach {name pin} {
    fast_clk ps/FCLK_CLK1 fast_reset_n ps/FCLK_RESET1_N
    ctrl_clk ps/FCLK_CLK0 ctrl_reset_n resets/peripheral_aresetn
} {
    create_bd_port -dir O $name
    connect_bd_net [get_bd_pins $pin] [get_bd_ports $name]
}
make_bd_intf_pins_external [get_bd_intf_pins regs/BRAM_PORTA]
set_property name regbus [get_bd_intf_ports BRAM_PORTA_0]
set_property CONFIG.READ_WRITE_MODE READ_WRITE [get_bd_intf_ports regbus]
create_bd_addr_seg -range 0x00001000 -offset 0x40000000 [get_bd_addr_spaces ps/Data] [get_bd_addr_segs regs/S_AXI/Mem0] SEG_Y044
regenerate_bd_layout
validate_bd_design
save_bd_design
set bdf [get_files */y044_ps.bd]
generate_target all $bdf
set wrapper [make_wrapper -files $bdf -top]
add_files -norecurse $wrapper
puts "Y044 generated $wrapper"
