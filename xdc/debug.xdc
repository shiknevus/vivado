create_debug_core u_ila_0 ila
set_property ALL_PROBE_SAME_MU true [get_debug_cores u_ila_0]
set_property ALL_PROBE_SAME_MU_CNT 2 [get_debug_cores u_ila_0]
set_property C_ADV_TRIGGER false [get_debug_cores u_ila_0]
set_property C_DATA_DEPTH 8192 [get_debug_cores u_ila_0]
set_property C_EN_STRG_QUAL true [get_debug_cores u_ila_0]
set_property C_INPUT_PIPE_STAGES 0 [get_debug_cores u_ila_0]
set_property C_TRIGIN_EN false [get_debug_cores u_ila_0]
set_property C_TRIGOUT_EN false [get_debug_cores u_ila_0]
set_property port_width 1 [get_debug_ports u_ila_0/clk]
connect_debug_port u_ila_0/clk [get_nets [list signal_ctrl_inst/clk_wiz_0_inst/inst/clk_100m]]
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe0]
set_property port_width 64 [get_debug_ports u_ila_0/probe0]
connect_debug_port u_ila_0/probe0 [get_nets [list {sync_ctrl_inst/pluse_width[0]} {sync_ctrl_inst/pluse_width[1]} {sync_ctrl_inst/pluse_width[2]} {sync_ctrl_inst/pluse_width[3]} {sync_ctrl_inst/pluse_width[4]} {sync_ctrl_inst/pluse_width[5]} {sync_ctrl_inst/pluse_width[6]} {sync_ctrl_inst/pluse_width[7]} {sync_ctrl_inst/pluse_width[8]} {sync_ctrl_inst/pluse_width[9]} {sync_ctrl_inst/pluse_width[10]} {sync_ctrl_inst/pluse_width[11]} {sync_ctrl_inst/pluse_width[12]} {sync_ctrl_inst/pluse_width[13]} {sync_ctrl_inst/pluse_width[14]} {sync_ctrl_inst/pluse_width[15]} {sync_ctrl_inst/pluse_width[16]} {sync_ctrl_inst/pluse_width[17]} {sync_ctrl_inst/pluse_width[18]} {sync_ctrl_inst/pluse_width[19]} {sync_ctrl_inst/pluse_width[20]} {sync_ctrl_inst/pluse_width[21]} {sync_ctrl_inst/pluse_width[22]} {sync_ctrl_inst/pluse_width[23]} {sync_ctrl_inst/pluse_width[24]} {sync_ctrl_inst/pluse_width[25]} {sync_ctrl_inst/pluse_width[26]} {sync_ctrl_inst/pluse_width[27]} {sync_ctrl_inst/pluse_width[28]} {sync_ctrl_inst/pluse_width[29]} {sync_ctrl_inst/pluse_width[30]} {sync_ctrl_inst/pluse_width[31]} {sync_ctrl_inst/pluse_width[32]} {sync_ctrl_inst/pluse_width[33]} {sync_ctrl_inst/pluse_width[34]} {sync_ctrl_inst/pluse_width[35]} {sync_ctrl_inst/pluse_width[36]} {sync_ctrl_inst/pluse_width[37]} {sync_ctrl_inst/pluse_width[38]} {sync_ctrl_inst/pluse_width[39]} {sync_ctrl_inst/pluse_width[40]} {sync_ctrl_inst/pluse_width[41]} {sync_ctrl_inst/pluse_width[42]} {sync_ctrl_inst/pluse_width[43]} {sync_ctrl_inst/pluse_width[44]} {sync_ctrl_inst/pluse_width[45]} {sync_ctrl_inst/pluse_width[46]} {sync_ctrl_inst/pluse_width[47]} {sync_ctrl_inst/pluse_width[48]} {sync_ctrl_inst/pluse_width[49]} {sync_ctrl_inst/pluse_width[50]} {sync_ctrl_inst/pluse_width[51]} {sync_ctrl_inst/pluse_width[52]} {sync_ctrl_inst/pluse_width[53]} {sync_ctrl_inst/pluse_width[54]} {sync_ctrl_inst/pluse_width[55]} {sync_ctrl_inst/pluse_width[56]} {sync_ctrl_inst/pluse_width[57]} {sync_ctrl_inst/pluse_width[58]} {sync_ctrl_inst/pluse_width[59]} {sync_ctrl_inst/pluse_width[60]} {sync_ctrl_inst/pluse_width[61]} {sync_ctrl_inst/pluse_width[62]} {sync_ctrl_inst/pluse_width[63]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe1]
set_property port_width 32 [get_debug_ports u_ila_0/probe1]
connect_debug_port u_ila_0/probe1 [get_nets [list {sync_ctrl_inst/trig_cnt[0]} {sync_ctrl_inst/trig_cnt[1]} {sync_ctrl_inst/trig_cnt[2]} {sync_ctrl_inst/trig_cnt[3]} {sync_ctrl_inst/trig_cnt[4]} {sync_ctrl_inst/trig_cnt[5]} {sync_ctrl_inst/trig_cnt[6]} {sync_ctrl_inst/trig_cnt[7]} {sync_ctrl_inst/trig_cnt[8]} {sync_ctrl_inst/trig_cnt[9]} {sync_ctrl_inst/trig_cnt[10]} {sync_ctrl_inst/trig_cnt[11]} {sync_ctrl_inst/trig_cnt[12]} {sync_ctrl_inst/trig_cnt[13]} {sync_ctrl_inst/trig_cnt[14]} {sync_ctrl_inst/trig_cnt[15]} {sync_ctrl_inst/trig_cnt[16]} {sync_ctrl_inst/trig_cnt[17]} {sync_ctrl_inst/trig_cnt[18]} {sync_ctrl_inst/trig_cnt[19]} {sync_ctrl_inst/trig_cnt[20]} {sync_ctrl_inst/trig_cnt[21]} {sync_ctrl_inst/trig_cnt[22]} {sync_ctrl_inst/trig_cnt[23]} {sync_ctrl_inst/trig_cnt[24]} {sync_ctrl_inst/trig_cnt[25]} {sync_ctrl_inst/trig_cnt[26]} {sync_ctrl_inst/trig_cnt[27]} {sync_ctrl_inst/trig_cnt[28]} {sync_ctrl_inst/trig_cnt[29]} {sync_ctrl_inst/trig_cnt[30]} {sync_ctrl_inst/trig_cnt[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe2]
set_property port_width 32 [get_debug_ports u_ila_0/probe2]
connect_debug_port u_ila_0/probe2 [get_nets [list {sync_ctrl_inst/n_inter_trig_num[0]} {sync_ctrl_inst/n_inter_trig_num[1]} {sync_ctrl_inst/n_inter_trig_num[2]} {sync_ctrl_inst/n_inter_trig_num[3]} {sync_ctrl_inst/n_inter_trig_num[4]} {sync_ctrl_inst/n_inter_trig_num[5]} {sync_ctrl_inst/n_inter_trig_num[6]} {sync_ctrl_inst/n_inter_trig_num[7]} {sync_ctrl_inst/n_inter_trig_num[8]} {sync_ctrl_inst/n_inter_trig_num[9]} {sync_ctrl_inst/n_inter_trig_num[10]} {sync_ctrl_inst/n_inter_trig_num[11]} {sync_ctrl_inst/n_inter_trig_num[12]} {sync_ctrl_inst/n_inter_trig_num[13]} {sync_ctrl_inst/n_inter_trig_num[14]} {sync_ctrl_inst/n_inter_trig_num[15]} {sync_ctrl_inst/n_inter_trig_num[16]} {sync_ctrl_inst/n_inter_trig_num[17]} {sync_ctrl_inst/n_inter_trig_num[18]} {sync_ctrl_inst/n_inter_trig_num[19]} {sync_ctrl_inst/n_inter_trig_num[20]} {sync_ctrl_inst/n_inter_trig_num[21]} {sync_ctrl_inst/n_inter_trig_num[22]} {sync_ctrl_inst/n_inter_trig_num[23]} {sync_ctrl_inst/n_inter_trig_num[24]} {sync_ctrl_inst/n_inter_trig_num[25]} {sync_ctrl_inst/n_inter_trig_num[26]} {sync_ctrl_inst/n_inter_trig_num[27]} {sync_ctrl_inst/n_inter_trig_num[28]} {sync_ctrl_inst/n_inter_trig_num[29]} {sync_ctrl_inst/n_inter_trig_num[30]} {sync_ctrl_inst/n_inter_trig_num[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe3]
set_property port_width 64 [get_debug_ports u_ila_0/probe3]
connect_debug_port u_ila_0/probe3 [get_nets [list {sync_ctrl_inst/inter_trig_cycle[0]} {sync_ctrl_inst/inter_trig_cycle[1]} {sync_ctrl_inst/inter_trig_cycle[2]} {sync_ctrl_inst/inter_trig_cycle[3]} {sync_ctrl_inst/inter_trig_cycle[4]} {sync_ctrl_inst/inter_trig_cycle[5]} {sync_ctrl_inst/inter_trig_cycle[6]} {sync_ctrl_inst/inter_trig_cycle[7]} {sync_ctrl_inst/inter_trig_cycle[8]} {sync_ctrl_inst/inter_trig_cycle[9]} {sync_ctrl_inst/inter_trig_cycle[10]} {sync_ctrl_inst/inter_trig_cycle[11]} {sync_ctrl_inst/inter_trig_cycle[12]} {sync_ctrl_inst/inter_trig_cycle[13]} {sync_ctrl_inst/inter_trig_cycle[14]} {sync_ctrl_inst/inter_trig_cycle[15]} {sync_ctrl_inst/inter_trig_cycle[16]} {sync_ctrl_inst/inter_trig_cycle[17]} {sync_ctrl_inst/inter_trig_cycle[18]} {sync_ctrl_inst/inter_trig_cycle[19]} {sync_ctrl_inst/inter_trig_cycle[20]} {sync_ctrl_inst/inter_trig_cycle[21]} {sync_ctrl_inst/inter_trig_cycle[22]} {sync_ctrl_inst/inter_trig_cycle[23]} {sync_ctrl_inst/inter_trig_cycle[24]} {sync_ctrl_inst/inter_trig_cycle[25]} {sync_ctrl_inst/inter_trig_cycle[26]} {sync_ctrl_inst/inter_trig_cycle[27]} {sync_ctrl_inst/inter_trig_cycle[28]} {sync_ctrl_inst/inter_trig_cycle[29]} {sync_ctrl_inst/inter_trig_cycle[30]} {sync_ctrl_inst/inter_trig_cycle[31]} {sync_ctrl_inst/inter_trig_cycle[32]} {sync_ctrl_inst/inter_trig_cycle[33]} {sync_ctrl_inst/inter_trig_cycle[34]} {sync_ctrl_inst/inter_trig_cycle[35]} {sync_ctrl_inst/inter_trig_cycle[36]} {sync_ctrl_inst/inter_trig_cycle[37]} {sync_ctrl_inst/inter_trig_cycle[38]} {sync_ctrl_inst/inter_trig_cycle[39]} {sync_ctrl_inst/inter_trig_cycle[40]} {sync_ctrl_inst/inter_trig_cycle[41]} {sync_ctrl_inst/inter_trig_cycle[42]} {sync_ctrl_inst/inter_trig_cycle[43]} {sync_ctrl_inst/inter_trig_cycle[44]} {sync_ctrl_inst/inter_trig_cycle[45]} {sync_ctrl_inst/inter_trig_cycle[46]} {sync_ctrl_inst/inter_trig_cycle[47]} {sync_ctrl_inst/inter_trig_cycle[48]} {sync_ctrl_inst/inter_trig_cycle[49]} {sync_ctrl_inst/inter_trig_cycle[50]} {sync_ctrl_inst/inter_trig_cycle[51]} {sync_ctrl_inst/inter_trig_cycle[52]} {sync_ctrl_inst/inter_trig_cycle[53]} {sync_ctrl_inst/inter_trig_cycle[54]} {sync_ctrl_inst/inter_trig_cycle[55]} {sync_ctrl_inst/inter_trig_cycle[56]} {sync_ctrl_inst/inter_trig_cycle[57]} {sync_ctrl_inst/inter_trig_cycle[58]} {sync_ctrl_inst/inter_trig_cycle[59]} {sync_ctrl_inst/inter_trig_cycle[60]} {sync_ctrl_inst/inter_trig_cycle[61]} {sync_ctrl_inst/inter_trig_cycle[62]} {sync_ctrl_inst/inter_trig_cycle[63]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe4]
set_property port_width 4 [get_debug_ports u_ila_0/probe4]
connect_debug_port u_ila_0/probe4 [get_nets [list {sync_ctrl_inst/mode_sel_d[0]} {sync_ctrl_inst/mode_sel_d[1]} {sync_ctrl_inst/mode_sel_d[2]} {sync_ctrl_inst/mode_sel_d[3]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe5]
set_property port_width 16 [get_debug_ports u_ila_0/probe5]
connect_debug_port u_ila_0/probe5 [get_nets [list {protect_ctrl_inst/adc_ch0_vol[0]} {protect_ctrl_inst/adc_ch0_vol[1]} {protect_ctrl_inst/adc_ch0_vol[2]} {protect_ctrl_inst/adc_ch0_vol[3]} {protect_ctrl_inst/adc_ch0_vol[4]} {protect_ctrl_inst/adc_ch0_vol[5]} {protect_ctrl_inst/adc_ch0_vol[6]} {protect_ctrl_inst/adc_ch0_vol[7]} {protect_ctrl_inst/adc_ch0_vol[8]} {protect_ctrl_inst/adc_ch0_vol[9]} {protect_ctrl_inst/adc_ch0_vol[10]} {protect_ctrl_inst/adc_ch0_vol[11]} {protect_ctrl_inst/adc_ch0_vol[12]} {protect_ctrl_inst/adc_ch0_vol[13]} {protect_ctrl_inst/adc_ch0_vol[14]} {protect_ctrl_inst/adc_ch0_vol[15]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe6]
set_property port_width 32 [get_debug_ports u_ila_0/probe6]
connect_debug_port u_ila_0/probe6 [get_nets [list {protect_ctrl_inst/adc_scaled_q[0]} {protect_ctrl_inst/adc_scaled_q[1]} {protect_ctrl_inst/adc_scaled_q[2]} {protect_ctrl_inst/adc_scaled_q[3]} {protect_ctrl_inst/adc_scaled_q[4]} {protect_ctrl_inst/adc_scaled_q[5]} {protect_ctrl_inst/adc_scaled_q[6]} {protect_ctrl_inst/adc_scaled_q[7]} {protect_ctrl_inst/adc_scaled_q[8]} {protect_ctrl_inst/adc_scaled_q[9]} {protect_ctrl_inst/adc_scaled_q[10]} {protect_ctrl_inst/adc_scaled_q[11]} {protect_ctrl_inst/adc_scaled_q[12]} {protect_ctrl_inst/adc_scaled_q[13]} {protect_ctrl_inst/adc_scaled_q[14]} {protect_ctrl_inst/adc_scaled_q[15]} {protect_ctrl_inst/adc_scaled_q[16]} {protect_ctrl_inst/adc_scaled_q[17]} {protect_ctrl_inst/adc_scaled_q[18]} {protect_ctrl_inst/adc_scaled_q[19]} {protect_ctrl_inst/adc_scaled_q[20]} {protect_ctrl_inst/adc_scaled_q[21]} {protect_ctrl_inst/adc_scaled_q[22]} {protect_ctrl_inst/adc_scaled_q[23]} {protect_ctrl_inst/adc_scaled_q[24]} {protect_ctrl_inst/adc_scaled_q[25]} {protect_ctrl_inst/adc_scaled_q[26]} {protect_ctrl_inst/adc_scaled_q[27]} {protect_ctrl_inst/adc_scaled_q[28]} {protect_ctrl_inst/adc_scaled_q[29]} {protect_ctrl_inst/adc_scaled_q[30]} {protect_ctrl_inst/adc_scaled_q[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe7]
set_property port_width 32 [get_debug_ports u_ila_0/probe7]
connect_debug_port u_ila_0/probe7 [get_nets [list {protect_ctrl_inst/target_half_scaled_q[0]} {protect_ctrl_inst/target_half_scaled_q[1]} {protect_ctrl_inst/target_half_scaled_q[2]} {protect_ctrl_inst/target_half_scaled_q[3]} {protect_ctrl_inst/target_half_scaled_q[4]} {protect_ctrl_inst/target_half_scaled_q[5]} {protect_ctrl_inst/target_half_scaled_q[6]} {protect_ctrl_inst/target_half_scaled_q[7]} {protect_ctrl_inst/target_half_scaled_q[8]} {protect_ctrl_inst/target_half_scaled_q[9]} {protect_ctrl_inst/target_half_scaled_q[10]} {protect_ctrl_inst/target_half_scaled_q[11]} {protect_ctrl_inst/target_half_scaled_q[12]} {protect_ctrl_inst/target_half_scaled_q[13]} {protect_ctrl_inst/target_half_scaled_q[14]} {protect_ctrl_inst/target_half_scaled_q[15]} {protect_ctrl_inst/target_half_scaled_q[16]} {protect_ctrl_inst/target_half_scaled_q[17]} {protect_ctrl_inst/target_half_scaled_q[18]} {protect_ctrl_inst/target_half_scaled_q[19]} {protect_ctrl_inst/target_half_scaled_q[20]} {protect_ctrl_inst/target_half_scaled_q[21]} {protect_ctrl_inst/target_half_scaled_q[22]} {protect_ctrl_inst/target_half_scaled_q[23]} {protect_ctrl_inst/target_half_scaled_q[24]} {protect_ctrl_inst/target_half_scaled_q[25]} {protect_ctrl_inst/target_half_scaled_q[26]} {protect_ctrl_inst/target_half_scaled_q[27]} {protect_ctrl_inst/target_half_scaled_q[28]} {protect_ctrl_inst/target_half_scaled_q[29]} {protect_ctrl_inst/target_half_scaled_q[30]} {protect_ctrl_inst/target_half_scaled_q[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe8]
set_property port_width 32 [get_debug_ports u_ila_0/probe8]
connect_debug_port u_ila_0/probe8 [get_nets [list {protect_ctrl_inst/target_half_scaled_q1[0]} {protect_ctrl_inst/target_half_scaled_q1[1]} {protect_ctrl_inst/target_half_scaled_q1[2]} {protect_ctrl_inst/target_half_scaled_q1[3]} {protect_ctrl_inst/target_half_scaled_q1[4]} {protect_ctrl_inst/target_half_scaled_q1[5]} {protect_ctrl_inst/target_half_scaled_q1[6]} {protect_ctrl_inst/target_half_scaled_q1[7]} {protect_ctrl_inst/target_half_scaled_q1[8]} {protect_ctrl_inst/target_half_scaled_q1[9]} {protect_ctrl_inst/target_half_scaled_q1[10]} {protect_ctrl_inst/target_half_scaled_q1[11]} {protect_ctrl_inst/target_half_scaled_q1[12]} {protect_ctrl_inst/target_half_scaled_q1[13]} {protect_ctrl_inst/target_half_scaled_q1[14]} {protect_ctrl_inst/target_half_scaled_q1[15]} {protect_ctrl_inst/target_half_scaled_q1[16]} {protect_ctrl_inst/target_half_scaled_q1[17]} {protect_ctrl_inst/target_half_scaled_q1[18]} {protect_ctrl_inst/target_half_scaled_q1[19]} {protect_ctrl_inst/target_half_scaled_q1[20]} {protect_ctrl_inst/target_half_scaled_q1[21]} {protect_ctrl_inst/target_half_scaled_q1[22]} {protect_ctrl_inst/target_half_scaled_q1[23]} {protect_ctrl_inst/target_half_scaled_q1[24]} {protect_ctrl_inst/target_half_scaled_q1[25]} {protect_ctrl_inst/target_half_scaled_q1[26]} {protect_ctrl_inst/target_half_scaled_q1[27]} {protect_ctrl_inst/target_half_scaled_q1[28]} {protect_ctrl_inst/target_half_scaled_q1[29]} {protect_ctrl_inst/target_half_scaled_q1[30]} {protect_ctrl_inst/target_half_scaled_q1[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe9]
set_property port_width 32 [get_debug_ports u_ila_0/probe9]
connect_debug_port u_ila_0/probe9 [get_nets [list {target_voltage[0]} {target_voltage[1]} {target_voltage[2]} {target_voltage[3]} {target_voltage[4]} {target_voltage[5]} {target_voltage[6]} {target_voltage[7]} {target_voltage[8]} {target_voltage[9]} {target_voltage[10]} {target_voltage[11]} {target_voltage[12]} {target_voltage[13]} {target_voltage[14]} {target_voltage[15]} {target_voltage[16]} {target_voltage[17]} {target_voltage[18]} {target_voltage[19]} {target_voltage[20]} {target_voltage[21]} {target_voltage[22]} {target_voltage[23]} {target_voltage[24]} {target_voltage[25]} {target_voltage[26]} {target_voltage[27]} {target_voltage[28]} {target_voltage[29]} {target_voltage[30]} {target_voltage[31]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe10]
set_property port_width 132 [get_debug_ports u_ila_0/probe10]
connect_debug_port u_ila_0/probe10 [get_nets [list {pwr_switch[0]} {pwr_switch[1]} {pwr_switch[2]} {pwr_switch[3]} {pwr_switch[4]} {pwr_switch[5]} {pwr_switch[6]} {pwr_switch[7]} {pwr_switch[8]} {pwr_switch[9]} {pwr_switch[10]} {pwr_switch[11]} {pwr_switch[12]} {pwr_switch[13]} {pwr_switch[14]} {pwr_switch[15]} {pwr_switch[16]} {pwr_switch[17]} {pwr_switch[18]} {pwr_switch[19]} {pwr_switch[20]} {pwr_switch[21]} {pwr_switch[22]} {pwr_switch[23]} {pwr_switch[24]} {pwr_switch[25]} {pwr_switch[26]} {pwr_switch[27]} {pwr_switch[28]} {pwr_switch[29]} {pwr_switch[30]} {pwr_switch[31]} {pwr_switch[32]} {pwr_switch[33]} {pwr_switch[34]} {pwr_switch[35]} {pwr_switch[36]} {pwr_switch[37]} {pwr_switch[38]} {pwr_switch[39]} {pwr_switch[40]} {pwr_switch[41]} {pwr_switch[42]} {pwr_switch[43]} {pwr_switch[44]} {pwr_switch[45]} {pwr_switch[46]} {pwr_switch[47]} {pwr_switch[48]} {pwr_switch[49]} {pwr_switch[50]} {pwr_switch[51]} {pwr_switch[52]} {pwr_switch[53]} {pwr_switch[54]} {pwr_switch[55]} {pwr_switch[56]} {pwr_switch[57]} {pwr_switch[58]} {pwr_switch[59]} {pwr_switch[60]} {pwr_switch[61]} {pwr_switch[62]} {pwr_switch[63]} {pwr_switch[64]} {pwr_switch[65]} {pwr_switch[66]} {pwr_switch[67]} {pwr_switch[68]} {pwr_switch[69]} {pwr_switch[70]} {pwr_switch[71]} {pwr_switch[72]} {pwr_switch[73]} {pwr_switch[74]} {pwr_switch[75]} {pwr_switch[76]} {pwr_switch[77]} {pwr_switch[78]} {pwr_switch[79]} {pwr_switch[80]} {pwr_switch[81]} {pwr_switch[82]} {pwr_switch[83]} {pwr_switch[84]} {pwr_switch[85]} {pwr_switch[86]} {pwr_switch[87]} {pwr_switch[88]} {pwr_switch[89]} {pwr_switch[90]} {pwr_switch[91]} {pwr_switch[92]} {pwr_switch[93]} {pwr_switch[94]} {pwr_switch[95]} {pwr_switch[96]} {pwr_switch[97]} {pwr_switch[98]} {pwr_switch[99]} {pwr_switch[100]} {pwr_switch[101]} {pwr_switch[102]} {pwr_switch[103]} {pwr_switch[104]} {pwr_switch[105]} {pwr_switch[106]} {pwr_switch[107]} {pwr_switch[108]} {pwr_switch[109]} {pwr_switch[110]} {pwr_switch[111]} {pwr_switch[112]} {pwr_switch[113]} {pwr_switch[114]} {pwr_switch[115]} {pwr_switch[116]} {pwr_switch[117]} {pwr_switch[118]} {pwr_switch[119]} {pwr_switch[120]} {pwr_switch[121]} {pwr_switch[122]} {pwr_switch[123]} {pwr_switch[124]} {pwr_switch[125]} {pwr_switch[126]} {pwr_switch[127]} {pwr_switch[128]} {pwr_switch[129]} {pwr_switch[130]} {pwr_switch[131]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe11]
set_property port_width 16 [get_debug_ports u_ila_0/probe11]
connect_debug_port u_ila_0/probe11 [get_nets [list {vi_monitor_inst/adc_filted_ch0[0]} {vi_monitor_inst/adc_filted_ch0[1]} {vi_monitor_inst/adc_filted_ch0[2]} {vi_monitor_inst/adc_filted_ch0[3]} {vi_monitor_inst/adc_filted_ch0[4]} {vi_monitor_inst/adc_filted_ch0[5]} {vi_monitor_inst/adc_filted_ch0[6]} {vi_monitor_inst/adc_filted_ch0[7]} {vi_monitor_inst/adc_filted_ch0[8]} {vi_monitor_inst/adc_filted_ch0[9]} {vi_monitor_inst/adc_filted_ch0[10]} {vi_monitor_inst/adc_filted_ch0[11]} {vi_monitor_inst/adc_filted_ch0[12]} {vi_monitor_inst/adc_filted_ch0[13]} {vi_monitor_inst/adc_filted_ch0[14]} {vi_monitor_inst/adc_filted_ch0[15]}]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe12]
set_property port_width 1 [get_debug_ports u_ila_0/probe12]
connect_debug_port u_ila_0/probe12 [get_nets [list i_enable_IBUF]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe13]
set_property port_width 1 [get_debug_ports u_ila_0/probe13]
connect_debug_port u_ila_0/probe13 [get_nets [list i_fault_rst_IBUF]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe14]
set_property port_width 1 [get_debug_ports u_ila_0/probe14]
connect_debug_port u_ila_0/probe14 [get_nets [list i_seq_cmd_IBUF]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe15]
set_property port_width 1 [get_debug_ports u_ila_0/probe15]
connect_debug_port u_ila_0/probe15 [get_nets [list sync_ctrl_inst/n_trig_done]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe16]
set_property port_width 1 [get_debug_ports u_ila_0/probe16]
connect_debug_port u_ila_0/probe16 [get_nets [list protect_ctrl_inst/o_bleed_ctrl]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe17]
set_property port_width 1 [get_debug_ports u_ila_0/probe17]
connect_debug_port u_ila_0/probe17 [get_nets [list pl_psm_en]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe18]
set_property port_width 1 [get_debug_ports u_ila_0/probe18]
connect_debug_port u_ila_0/probe18 [get_nets [list ps_psm_en]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe19]
set_property port_width 1 [get_debug_ports u_ila_0/probe19]
connect_debug_port u_ila_0/probe19 [get_nets [list sync_ctrl_inst/psm_en]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe20]
set_property port_width 1 [get_debug_ports u_ila_0/probe20]
connect_debug_port u_ila_0/probe20 [get_nets [list sync_ctrl_inst/sync_flag]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe21]
set_property port_width 1 [get_debug_ports u_ila_0/probe21]
connect_debug_port u_ila_0/probe21 [get_nets [list sync_ctrl_inst/sync_flag_r0]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe22]
set_property port_width 1 [get_debug_ports u_ila_0/probe22]
connect_debug_port u_ila_0/probe22 [get_nets [list sync_ctrl_inst/sync_flag_r1]]
create_debug_port u_ila_0 probe
set_property PROBE_TYPE DATA_AND_TRIGGER [get_debug_ports u_ila_0/probe23]
set_property port_width 1 [get_debug_ports u_ila_0/probe23]
connect_debug_port u_ila_0/probe23 [get_nets [list vi_monitor_inst/updata_valid]]
set_property C_CLK_INPUT_FREQ_HZ 300000000 [get_debug_cores dbg_hub]
set_property C_ENABLE_CLK_DIVIDER false [get_debug_cores dbg_hub]
set_property C_USER_SCAN_CHAIN 1 [get_debug_cores dbg_hub]
connect_debug_port dbg_hub/clk [get_nets clk_100m]
