module adc_calc(
    input                               clk_100m                   ,
    input                               clk_100m_rstn              ,
    input              [  15:0]         adc_cdc_data               ,
    input                               adc_cdc_valid              ,

    output reg         [  15:0]         adc_value                  ,
    output reg                          adc_value_valid             
);

reg		[31:0]	temp;
reg				adc_value_valid_d;

always @(posedge clk_100m or negedge clk_100m_rstn) begin
	if (!clk_100m_rstn) begin
		temp <= 0;
		adc_value_valid_d <= 0;
	end
	else if (adc_cdc_valid) begin
		adc_value_valid_d <= 1;
		//5000 = 4096 + 512 + 256 + 128 + 8
    	temp <= (adc_cdc_data << 12) +   // 4096±¶
    	        (adc_cdc_data << 9)  +   // 512±¶
    	        (adc_cdc_data << 8)  +   // 256±¶
    	        (adc_cdc_data << 7)  +   // 128±¶
    	        (adc_cdc_data << 3);     // 8±¶
	end
	else begin
		adc_value_valid_d <= 0;
	end
end

always @(posedge clk_100m or negedge clk_100m_rstn) begin
	if (!clk_100m_rstn) begin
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
