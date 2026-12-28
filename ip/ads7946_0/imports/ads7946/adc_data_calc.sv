module adc_data_calc (
    input                               clk_100m                   ,
    input                               clk_100m_rstn              ,
    input                               clk_160m                   ,
    input                               clk_160m_rstn              ,

    input                               adc_data_valid             ,
    input                               adc_channel                ,// 0：通道1电流   1：通道0电压
    input              [  13:0]         adc_data                   ,

    output             [  13:0]         adc_data_ch0               ,
    output                              adc_data_ch0_valid         ,
    output             [  13:0]         adc_data_ch1               ,
    output                              adc_data_ch1_valid         ,
    output             [  15:0]         adc_value_ch0              ,
    output                              adc_value_ch0_valid        ,
    output             [  15:0]         adc_value_ch1              ,
    output                              adc_value_ch1_valid         
);

wire   	[15:0]	m_axis_tdata1;
wire	[15:0]	m_axis_tdata2;

assign adc_data_ch0 = m_axis_tdata1[13:0];
assign adc_data_ch1 = m_axis_tdata2[13:0];

cdc_fifo cdc_fifo_ch0 (
  .m_aclk(clk_100m),                // input wire m_aclk
  .s_aclk(clk_160m),                // input wire s_aclk
  .s_aresetn(clk_160m_rstn),          // input wire s_aresetn
  .s_axis_tvalid(adc_data_valid && !adc_channel),  // input wire s_axis_tvalid
  .s_axis_tready(),  // output wire s_axis_tready
  .s_axis_tdata({2'd0, adc_data}),    // input wire [15 : 0] s_axis_tdata
  .m_axis_tvalid(adc_data_ch0_valid),  // output wire m_axis_tvalid
  .m_axis_tready(1),  // input wire m_axis_tready
  .m_axis_tdata(m_axis_tdata1)    // output wire [15 : 0] m_axis_tdata
);

adc_calc adc_ch0_cdc(
	.clk_100m		(clk_100m),
	.clk_100m_rstn	(clk_100m_rstn),
	.adc_cdc_data	(m_axis_tdata1),
	.adc_cdc_valid	(adc_data_ch0_valid),

	.adc_value		(adc_value_ch0),
	.adc_value_valid(adc_value_ch0_valid)	
);

cdc_fifo cdc_fifo_ch1 (
  .m_aclk(clk_100m),                // input wire m_aclk
  .s_aclk(clk_160m),                // input wire s_aclk
  .s_aresetn(clk_160m_rstn),          // input wire s_aresetn
  .s_axis_tvalid(adc_data_valid && adc_channel),  // input wire s_axis_tvalid
  .s_axis_tready(),  // output wire s_axis_tready
  .s_axis_tdata({2'd0, adc_data}),    // input wire [15 : 0] s_axis_tdata
  .m_axis_tvalid(adc_data_ch1_valid),  // output wire m_axis_tvalid
  .m_axis_tready(1),  // input wire m_axis_tready
  .m_axis_tdata(m_axis_tdata2)    // output wire [15 : 0] m_axis_tdata
);

adc_calc adc_ch1_cdc(
	.clk_100m		(clk_100m),
	.clk_100m_rstn	(clk_100m_rstn),
	.adc_cdc_data	(m_axis_tdata2),
	.adc_cdc_valid	(adc_data_ch1_valid),

	.adc_value		(adc_value_ch1),
	.adc_value_valid(adc_value_ch1_valid)	
);

endmodule