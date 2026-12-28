`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/08/01 15:38:25
// Design Name: 
// Module Name: tb_sync_ctrl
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


module tb_sync_ctrl(

    );


reg                             clk_100m        ;
reg                             rst_n           ;
reg            [   3:0]         mode_sel        ;
reg                             pl_psm_en       ;
reg                             ps_psm_en       ;
reg            [  63:0]         trig_interval   ;
reg            [  31:0]         trig_num        ;
reg            [  31:0]         trig_width      ;
reg                             i_seq_cmd       ;

wire                     n_trig_done    ;
wire    [  31:0]         trig_cnt       ;
wire                     sync_flag      ;

always #5 clk_100m = ~clk_100m;

initial begin
    clk_100m = 0;
    rst_n = 0;
    mode_sel = 0;
    pl_psm_en = 0;
    ps_psm_en = 0;
    trig_interval = 0;
    trig_num = 0;
    trig_width = 0;
    i_seq_cmd = 0;
	trig_interval = 10000;
    trig_num = 10;
    trig_width = 100;

	#100
	rst_n = 1;
	pl_psm_en = 1;
    ps_psm_en = 1;
end


sync_ctrl sync_ctrl_inst(
    .clk_100m             (clk_100m             )      ,
    .rst_n                (rst_n                )      ,
    .mode_sel             (mode_sel             )      ,//0：内触发多脉冲模式  1：内触发直流pwm模式  2：内触发多脉冲pwm模式	3：点动模式	4：外触发脉冲模式
    .pl_psm_en            (pl_psm_en            )      ,//软件开使能
    .ps_psm_en            (ps_psm_en            )      ,//硬件使能
    .trig_interval        (trig_interval        )      ,//触发间隔
    .trig_num             (trig_num             )      ,//触发次数
    .trig_width           (trig_width           )      ,//触发脉宽
    .i_seq_cmd            (i_seq_cmd            )      ,//时序指令
    
    .n_trig_done     (n_trig_done     )           ,
    .trig_cnt        (trig_cnt        )           ,
    .sync_flag       (sync_flag       )            
);
endmodule
