module dac_data_calc(
	input			clk_100m		,
	input			rst_n			,
	input	[15:0]	dac_vol_ch0		,
	input	[15:0]	dac_vol_ch1		,

	output 	[11:0]	dac_data_ch0	,
	output 	[11:0]	dac_data_ch1	
);

reg		[31:0]	temp0;
reg		[31:0]	temp1;
wire	[39:0]	m_axis_dout_tdata0;
wire	[39:0]	m_axis_dout_tdata1;

assign	dac_data_ch0 = m_axis_dout_tdata0[19:8];
assign	dac_data_ch1 = m_axis_dout_tdata1[19:8];

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		temp0 <= 1;
		temp1 <= 1;
	end
	else begin
		temp0 <= (dac_vol_ch0 >= 10000) ? {20'd9999, 12'd0} : {4'd0, dac_vol_ch0, 12'd0};
		temp1 <= (dac_vol_ch1 >= 10000) ? {20'd9999, 12'd0} : {4'd0, dac_vol_ch1, 12'd0};
	end
end


div_dac_calc div_dac_calc_inst0 (
  .aclk(clk_100m),                                      // input wire aclk
  .s_axis_divisor_tvalid(1),    // input wire s_axis_divisor_tvalid
  .s_axis_divisor_tdata(16'd10_000),      // input wire [15 : 0] s_axis_divisor_tdata
  .s_axis_dividend_tvalid(1),  // input wire s_axis_dividend_tvalid
  .s_axis_dividend_tdata(temp0),    // input wire [31 : 0] s_axis_dividend_tdata
  .m_axis_dout_tvalid(),          // output wire m_axis_dout_tvalid
  .m_axis_dout_tdata(m_axis_dout_tdata0)            // output wire [39 : 0] m_axis_dout_tdata
);

div_dac_calc div_dac_calc_inst1 (
  .aclk(clk_100m),                                      // input wire aclk
  .s_axis_divisor_tvalid(1),    // input wire s_axis_divisor_tvalid
  .s_axis_divisor_tdata(16'd10_000),      // input wire [15 : 0] s_axis_divisor_tdata
  .s_axis_dividend_tvalid(1),  // input wire s_axis_dividend_tvalid
  .s_axis_dividend_tdata(temp1),    // input wire [31 : 0] s_axis_dividend_tdata
  .m_axis_dout_tvalid(),          // output wire m_axis_dout_tvalid
  .m_axis_dout_tdata(m_axis_dout_tdata1)            // output wire [39 : 0] m_axis_dout_tdata
);

endmodule
