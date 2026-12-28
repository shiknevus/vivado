`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/10/09 19:41:45
// Design Name: 
// Module Name: project_tb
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


module project_tb(

    );
reg clk_100m;
reg rst_n;
reg   [31:0]          target_voltage;
reg   [15:0]          adc_ch0_vol;

wire   pl_psm_en;
wire o_bleed_ctrl ;

initial begin
    clk_100m = 0;
    rst_n = 0;
    target_voltage = 0;
    adc_ch0_vol = 0;


    #1000
    rst_n = 1;
    target_voltage = 32'd1024;
    adc_ch0_vol = 16'd600;

    #10000
    target_voltage = 32'd600;
    adc_ch0_vol = 16'd1024;

        #10000

    target_voltage = 32'd1024;
    adc_ch0_vol = 16'd600;

            #10000
    target_voltage = 32'd8192;
    adc_ch0_vol = 16'd6;

end

always #10 clk_100m = ~clk_100m;

protect_ctrl protect_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .mode_sel                          (                  ),
	//硬件接口
    .i_enable                          (                  ),//使能/关断信号-z	0有光
    .i_bleed_fb                        (                ),//泄放反馈（IN）	0有光
    .o_reset                           (                   ),//复位 				0发光
    .i_fault_rst                       (               ),//故障复位-z		0有光
    .o_oc_detec                        (                ),//过流功能检测		0发光
    .o_state_back                      (              ),//状态回令-z		0发光
    .o_backup1                         (                 ),//备份1（OUT）		0发光
    .o_fault                           (                   ),//故障信号-z		0发光
    .o_bleed_ctrl                      (o_bleed_ctrl              ),//泄放控制（OUT）	0发光
    .i_backup1_z                       (               ),//备份1入-z			0有光
    .o_backup1_out_z                   (           ),//备份1（OUT）-z	0发光
    .o_plc_en                          (                  ),//PLC使能			0使能
    .i_plc_state_fb                    (            ),//PLC状态反馈		1正常
    .i_total_fault                     (             ),//总故障			0有光
    .i_fire_fault                      (              ),//打火故障			0有光
    .i_ov_fault                        (                ),//过压故障			0有光
    .i_oc_fault                        (                ),//过流故障			0有光
    .i_backup1                         (                 ),//备份1（IN）		0有光
    .i_discharge_rod_fault             (     ),//放电棒故障（IN）	0有光
	//上位机交互
    .oc_detec_cmd                      (              ),//过流功能检测
    .fault_clr_cmd                     (             ),//故障清除
    .bleed_ctrl_cmd                    (            ),//泄放控制
    .ps_psm_en                         (                 ),
    .sync_flag                         (                 ),

    .plc_state_fb                      (              ),
    .discharge_rod_fault               (       ),
    .total_fault                       (               ),
    .bleed_fb                          (                  ),
    .fire_fault                        (                ),
    .pl_psm_en                         (pl_psm_en                 ),
    .target_voltage                    (target_voltage            ),
    .adc_ch0_vol                       (adc_ch0_vol                 )
);










endmodule
