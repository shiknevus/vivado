module adc_data_calc (
	input				clk_100m	,
	input				clk_160m	,
	input				rst_n		,

	input				adc_data_valid	,
	input				adc_channel		, // 0：通道1电流   1：通道0电压
	input	[13:0]		adc_data		,

	output	[15:0]		adc_value_ch0	,
	output				adc_value_ch0_valid,
	output	[15:0]		adc_value_ch1	,
	output				adc_value_ch1_valid
);

wire			fifo_vol_valid;
wire	[15:0]	fifo_vol_data;
wire			fifo_curr_valid;
wire	[15:0]	fifo_curr_data;


reg [2:0] rst_160m_sync_reg;
wire	fifo_rst_n;

always @(posedge clk_160m or negedge rst_n) begin
    if (!rst_n) begin
        // 异步复位有效时，立即全部置1
        rst_160m_sync_reg <= 3'b000;
    end else begin
        // 异步复位释放后，移位同步
        rst_160m_sync_reg <= {rst_160m_sync_reg[1:0], 1'b1};
    end
end

assign fifo_rst_n = rst_160m_sync_reg[2];  // 同步复位信号输出



cdc_fifo cdc_fifo_ch0 (
  .m_aclk(clk_100m),                // input wire m_aclk
  .s_aclk(clk_160m),                // input wire s_aclk
  .s_aresetn(fifo_rst_n),          // input wire s_aresetn
  .s_axis_tvalid(adc_data_valid && !adc_channel),  // input wire s_axis_tvalid
  .s_axis_tready(),  // output wire s_axis_tready
  .s_axis_tdata({2'd0, adc_data}),    // input wire [15 : 0] s_axis_tdata
  .m_axis_tvalid(fifo_vol_valid),  // output wire m_axis_tvalid
  .m_axis_tready(1),  // input wire m_axis_tready
  .m_axis_tdata(fifo_vol_data)    // output wire [15 : 0] m_axis_tdata
);

adc_calc adc_ch0_cdc(
	.clk_100m		(clk_100m),
	.rst_n			(rst_n),
	.adc_cdc_data	(fifo_vol_data),
	.adc_cdc_valid	(fifo_vol_valid),

	.adc_value		(adc_value_ch0),
	.adc_value_valid(adc_value_ch0_valid)	
);

cdc_fifo cdc_fifo_ch1 (
  .m_aclk(clk_100m),                // input wire m_aclk
  .s_aclk(clk_160m),                // input wire s_aclk
  .s_aresetn(fifo_rst_n),          // input wire s_aresetn
  .s_axis_tvalid(adc_data_valid && adc_channel),  // input wire s_axis_tvalid
  .s_axis_tready(),  // output wire s_axis_tready
  .s_axis_tdata({2'd0, adc_data}),    // input wire [15 : 0] s_axis_tdata
  .m_axis_tvalid(fifo_curr_valid),  // output wire m_axis_tvalid
  .m_axis_tready(1),  // input wire m_axis_tready
  .m_axis_tdata(fifo_curr_data)    // output wire [15 : 0] m_axis_tdata
);

adc_calc adc_ch1_cdc(
	.clk_100m		(clk_100m),
	.rst_n			(rst_n),
	.adc_cdc_data	(fifo_curr_data),
	.adc_cdc_valid	(fifo_curr_valid),

	.adc_value		(adc_value_ch1),
	.adc_value_valid(adc_value_ch1_valid)	
);

endmodule