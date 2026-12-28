`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/07/31 15:41:08
// Design Name: 
// Module Name: tb_mode0_ctrl
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_mode0_ctrl(

    );

reg                              clk_100m              ;
reg                              rst_n                 ;
reg                              sync_flag             ;
reg             [  31:0]         target_voltage        ;
reg             [  15:0]         module_int_800v       ;
reg             [  15:0]         module_int_400v       ;
reg             [ 131:0]         pwr_map               ;
reg                              ramp_busy             ;
reg             [ 131:0]         ramp_switch_states    ;
reg             [   3:0]         mode_sel              ;

wire        [ 131:0]         mode0_switch_states    ;

always #5 clk_100m = ~clk_100m;

initial begin
	clk_100m            = 0;
	rst_n               = 0;
	sync_flag           = 0;
	target_voltage      = 400;
	module_int_800v     = 0;
	module_int_400v     = 1;
	pwr_map             = {132{1'b1}};
	ramp_busy           = 0;
	ramp_switch_states  = 0;
	mode_sel            = 0;

	#100
	rst_n = 1;
	sync_flag = 1;
end

mode0_ctrl mode0_ctrl_inst0(
    .clk_100m                (clk_100m                )   ,
    .rst_n                   (rst_n                   )   ,
    .sync_flag               (sync_flag               )   ,
    .target_voltage          (target_voltage          )   ,
    .module_int_800v         (module_int_800v         )   ,
    .module_int_400v         (module_int_400v         )   ,
    .pwr_map                 (pwr_map                 )   ,// 健康模块映射
    .ramp_busy               (ramp_busy               )   ,
    .ramp_switch_states      (ramp_switch_states      )   ,
    .mode_sel                (mode_sel                )   ,//0：脉冲模式  1：直流pwm模式  2：脉冲pwm模式

    .mode0_switch_states         (mode0_switch_states)
);
endmodule
