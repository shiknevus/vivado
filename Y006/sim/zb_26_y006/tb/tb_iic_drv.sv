`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/23 11:12:48
// Design Name: 
// Module Name: tb_iic_drv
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


module tb_iic_drv( );

reg           clk_100m    ;
reg           rst_n       ;
reg           iic_start   ;
reg   [3:0]   byte_num    ;
reg   [7:0]   byte1_data  ;
reg   [7:0]   byte2_data  ;
reg   [7:0]   byte3_data  ;
reg   [7:0]   byte4_data  ;
reg   [7:0]   byte5_data  ;
reg   [7:0]   byte6_data  ;
reg   [7:0]   byte7_data  ;
reg   [7:0]   byte8_data  ;
reg   [7:0]   byte9_data  ;
reg   [7:0]   byte10_data ;
reg   [7:0]   byte11_data ;
reg   [7:0]   byte12_data ;
reg   [7:0]   byte13_data ;
reg   [7:0]   byte14_data ;
reg   [7:0]   byte15_data ;
reg   [7:0]   byte16_data ;



wire		iic_busy	;
wire     	iic_done    ;
wire    	iic_scl     ;
wire		iic_sda		;

assign iic_sda = 1'b0;

always #5 clk_100m = ~clk_100m;

initial begin
	clk_100m = 0;
	rst_n = 0;
	iic_start = 0;
	byte_num = 0;
	byte1_data = 0;
	byte2_data = 0;
	byte3_data = 0;
	byte4_data = 0;
	byte5_data = 0;
	byte6_data = 0;
	byte7_data = 0;
	byte8_data = 0;
	byte9_data = 0;
	byte10_data = 0;
	byte11_data = 0;
	byte12_data = 0;
	byte13_data = 0;
	byte14_data = 0;
	byte15_data = 0;
	byte16_data = 0;
	#100
	rst_n = 1;
	byte_num = 1;
	byte1_data = 16'ha0;
	byte2_data = 16'ha1;
	byte3_data = 16'ha2;
	byte4_data = 16'ha3;
	byte5_data = 16'ha4;
	byte6_data = 16'ha5;
	byte7_data = 16'ha6;
	byte8_data = 16'ha7;
	byte9_data = 16'ha8;
	byte10_data = 16'ha9;
	byte11_data = 16'haa;
	byte12_data = 16'hab;
	byte13_data = 16'hac;
	byte14_data = 16'had;
	byte15_data = 16'hae;
	byte16_data = 16'haf;
	#100
	iic_start = 1;
	#10
	iic_start = 0;
end

iic_drv iic_drv_inst(
    .clk_100m    (clk_100m    ),
    .rst_n       (rst_n       ),
    .iic_start   (iic_start   ),   // 开始信号脉冲
    .byte_num    (byte_num    ),   // 发送的字节数 (1~16)
    .byte1_data  (byte1_data  ),
    .byte2_data  (byte2_data  ),
    .byte3_data  (byte3_data  ),
    .byte4_data  (byte4_data  ),
    .byte5_data  (byte5_data  ),
    .byte6_data  (byte6_data  ),
    .byte7_data  (byte7_data  ),
    .byte8_data  (byte8_data  ),
    .byte9_data  (byte9_data  ),
    .byte10_data (byte10_data ),
    .byte11_data (byte11_data ),
    .byte12_data (byte12_data ),
    .byte13_data (byte13_data ),
    .byte14_data (byte14_data ),
    .byte15_data (byte15_data ),
    .byte16_data (byte16_data ),

	.iic_busy	(iic_busy	),
    .iic_done   (iic_done   ) ,
    .iic_scl    (iic_scl    ) ,
    .iic_sda	(iic_sda	)
);
endmodule
