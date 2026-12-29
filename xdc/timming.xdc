create_clock -name sys_clk -period 10.000 [get_ports sys_clk_p]
create_clock -name clk_lvds -period 5.000 [get_ports lvds4_p]



#set_clock_groups -asynchronous -group [get_clocks [list sys_clk_p [get_clocks -of_objects [get_pins signal_ctrl_inst/clk_wiz_0_inst/inst/mmcm_adv_inst/CLKOUT0]] [get_clocks -of_objects [get_pins signal_ctrl_inst/clk_wiz_0_inst/inst/mmcm_adv_inst/CLKOUT1]] [get_clocks -of_objects [get_pins signal_ctrl_inst/clk_wiz_0_inst/inst/mmcm_adv_inst/CLKOUT2]]]]


# 2. 设置异步时钟组（简化版）
# 异步时钟组设置
set_clock_groups -asynchronous \
    -group [get_clocks -include_generated_clocks sys_clk] \
    -group [get_clocks -include_generated_clocks clk_lvds] \
    -group [get_clocks -include_generated_clocks clk_fpga_0]


