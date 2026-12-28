# Apply to the tb_system.wlf dataset or to a live tb_system run with +acc.
view wave
delete wave *
add wave -divider {A3 sampling}
add wave -group ADC /tb_system/cs_n /tb_system/sclk /tb_system/sel /tb_system/miso /tb_system/fiber
add wave -radix unsigned /tb_system/a4/raw_v /tb_system/a4/raw_i
add wave /tb_system/a4/adc_ok /tb_system/a4/adc_fresh
add wave -divider {A5 feedback}
add wave -group LAN2 /tb_system/lan2_clk /tb_system/lan2_d
add wave /tb_system/a4/link_ok /tb_system/a4/link_fresh
add wave -radix unsigned /tb_system/a4/link_seq
add wave -radix hexadecimal /tb_system/dark /tb_system/a4/loss /tb_system/a4/u_control/quarantine
add wave -radix unsigned /tb_system/a4/u_control/changes /tb_system/a4/u_control/available_kv
add wave -divider {A4 control}
add wave -radix unsigned /tb_system/a4/u_control/state /tb_system/a4/u_control/demand
add wave /tb_system/a4/u_control/plateau /tb_system/a4/u_control/qualified
add wave /tb_system/a4/u_control/reply /tb_system/a4/u_control/healthy
add wave /tb_system/a4/u_control/impossible /tb_system/a4/u_control/feasible
add wave -radix hexadecimal /tb_system/lit /tb_system/a4/u_control/faults
add wave -group AP3_AP6 -radix hexadecimal /tb_system/b0 /tb_system/b1 /tb_system/b2 /tb_system/b3
add wave /tb_system/r /tb_system/bz
configure wave -timelineunits us
configure wave -namecolwidth 270
configure wave -signalnamewidth 1
wave zoom full
