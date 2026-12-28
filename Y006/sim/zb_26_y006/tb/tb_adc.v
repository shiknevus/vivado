`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/03/19 18:59:39
// Design Name: 
// Module Name: tb_adc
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


module tb_adc();

reg clk_160m;
reg rst_n;
wire ch_sel;
wire cs_n;
wire sclk;
reg	sdo;


always #5 clk_160m = ~clk_160m;

initial begin
	clk_160m = 0;
	rst_n = 0;
	sdo = 1;
	#100 rst_n = 1;
	#1000000 $finish;
end


ads7946_drv ads7946_drv_inst(
    // 系统接口
    .clk_160m(clk_160m),      // 160MHz系统时钟
    .rst_n(rst_n),        // 复位信号，低电平有效
    .enable(1),       // 使能连续转换，高电平有效
    
    // ADS7946硬件接口
    .ch_sel	(ch_sel	),       // 通道选择输出，连接到CH SEL引脚
    .cs_n	(cs_n	),         // 片选信号，低电平有效
    .sclk	(sclk	),         // 串行时钟，40MHz
    .sdo	(sdo	)         // 串行数据输入，来自SDO引脚
);
endmodule
