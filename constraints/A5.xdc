# 100 MHz board clock is provisional. FPGA pinout and differential adaptation
# of the 3+1 pairs require the 963 and 966 schematics.
create_clock -period 10.000 -name rx100 [get_ports clk_100]
create_generated_clock -name lan2_out -source [get_ports clk_100] -divide_by 2 [get_ports lan2_clk]
set_output_delay -clock lan2_out -max 4.000 [get_ports {lan2_d[*]}]
set_output_delay -clock lan2_out -min -1.000 [get_ports {lan2_d[*]}]
# link_d updates only on the 100 MHz edge that makes lan2_clk fall.
# It is clock-enabled OFF on the coincident rising capture edge. The next
# possible transition is one rx100 period later. See tb_link assertions.
set_multicycle_path 1 -hold -start -from [get_cells -hier -filter {NAME =~ *u_feedback/link_d_reg* && IS_SEQUENTIAL}] -to [get_ports {lan2_d[*]}]
set_false_path -from [get_ports {ap3_rx_n[*] ap4_rx_n[*] ap5_rx_n[*] ap6_rx_n[*]}] -to [get_cells -hier -filter {ASYNC_REG == TRUE}]
