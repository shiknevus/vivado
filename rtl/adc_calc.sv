`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/03/16 10:52:59
// Design Name: 
// Module Name: adc_calc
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


module adc_calc(
	input				clk_100m		,
	input				rst_n			,
	input	[15:0]		adc_cdc_data	,
	input				adc_cdc_valid	,

	output	reg	[15:0]		adc_value		,
	output	reg				adc_value_valid	
);

reg		[31:0]	temp;
reg				adc_value_valid_d;

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		temp <= 0;
		adc_value_valid_d <= 0;
	end
	else if (adc_cdc_valid) begin
		adc_value_valid_d <= 1;
		//5000 = 4096 + 512 + 256 + 128 + 8
    	temp <= (adc_cdc_data << 12) +   // 4096倍
    	        (adc_cdc_data << 9)  +   // 512倍
    	        (adc_cdc_data << 8)  +   // 256倍
    	        (adc_cdc_data << 7)  +   // 128倍
    	        (adc_cdc_data << 3);     // 8倍
	end
	else begin
		adc_value_valid_d <= 0;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		adc_value <= 0;
		adc_value_valid <= 0;
	end
	else if (adc_value_valid_d) begin
		adc_value <= temp >> 14;
		adc_value_valid <= 1;
	end
	else begin
		adc_value_valid <= 0;
	end
end


endmodule
