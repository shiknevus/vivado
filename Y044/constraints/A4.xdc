# A4 is a logical I/O build. No PACKAGE_PIN is inferred from a 006 board.
# ctrl_clk and fast_clk come from PS7 FCLK0 and FCLK1 (100 MHz and 200 MHz).
create_clock -name lan2_fwd -period 20.000 [get_ports lan2_clk]
# Proposed LAN2 timing budget only. Sender launches at the falling edge.
set_input_delay -clock lan2_fwd -clock_fall -max 4.000 [get_ports {lan2_d[*]}]
set_input_delay -clock lan2_fwd -clock_fall -min -1.000 [get_ports {lan2_d[*]}]
# No global asynchronous clock groups. Cut the first stage only.
set_false_path -from [get_ports xt21_fiber_rx] -to [get_cells -hier -filter {ASYNC_REG == TRUE}]
set_false_path -from [get_ports {safety_chain_ok plc_ok remote_select xs12_4_dev2_ok xs12_8_power_fb xs12_9_earth2 xs13_*}] -to [get_cells -hier -filter {ASYNC_REG == TRUE}]
set_false_path -from [get_ports {ap7_rx_n[12] ap7_rx_n[13] ap7_rx_n[14]}] -to [get_cells -hier -filter {ASYNC_REG == TRUE}]
# Async presets have no launch clock. Their outputs enter a two-flop synchronizer.
set_false_path -from [get_ports {ap7_rx_n[15] ap7_rx_n[16] ap7_rx_n[17] ap7_rx_n[18] ap7_rx_n[19] total_fault}] -to [get_pins -hier -filter {REF_PIN_NAME == PRE && NAME =~ *u_trips*}]
set_false_path -to [get_pins -hier -filter {REF_PIN_NAME == D && NAME =~ *u_cdc/u_req/meta_reg*/D}]
set_false_path -to [get_pins -hier -filter {REF_PIN_NAME == D && NAME =~ *u_cdc/u_ack/meta_reg*/D}]
# Only the stable snapshot crosses unregistered. Req/ack ensures the source
# cannot change it until after the receiver has captured it.
set_max_delay 9.000 -datapath_only -from [get_cells -hier -filter {NAME =~ *u_link/u_cdc/held_reg* && IS_SEQUENTIAL}] -to [get_cells -hier -filter {NAME =~ *u_link/u_cdc/data_reg* && IS_SEQUENTIAL}]
set_max_delay 9.000 -datapath_only -from [get_cells -hier -filter {NAME =~ *u_rx/u_cdc/held_reg* && IS_SEQUENTIAL}] -to [get_cells -hier -filter {NAME =~ *u_rx/u_cdc/data_reg* && IS_SEQUENTIAL}]
