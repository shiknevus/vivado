`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/23 19:54:38
// Design Name: 
// Module Name: tb_dac_data_calc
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


module tb_dac_data_calc();

reg			clk_100m		;
reg			rst_n			;
reg	[15:0]	dac_vol_ch0		;
reg	[15:0]	dac_vol_ch1		;

wire	[11:0]	dac_data_ch0;
wire	[11:0]	dac_data_ch1;

always #5 clk_100m = ~clk_100m;

initial begin
	clk_100m = 0;
	rst_n = 0;
	dac_vol_ch0 = 10000;
	dac_vol_ch1 = 0;
	#100
	rst_n = 1;
	#100
	dac_vol_ch0 = 5000;
	#100
	dac_vol_ch0 = 1000;
	#100
	dac_vol_ch0 = 10;

end

dac_data_calc dac_data_calc_inst(
	.clk_100m		(clk_100m		),
	.rst_n			(rst_n			),
	.dac_vol_ch0	(dac_vol_ch0	)	,
	.dac_vol_ch1	(dac_vol_ch1	)	,

	.dac_data_ch0	(dac_data_ch0	),
	.dac_data_ch1	(dac_data_ch1	)
);
endmodule
