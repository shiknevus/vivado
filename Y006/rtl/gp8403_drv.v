module gp8403_drv(
	input           clk_100m    ,
    input           rst_n       ,
	input	[15:0]	dac_ch0_oc	,
	input	[15:0]	dac_ch1_ov	,

	output			iic_scl		,
	inout			iic_sda		
);

parameter	INIT		= 4'd0,
			WAIT_INIT	= 4'd1,
			VOL_CFG		= 4'd2,
			WAIT_CFG	= 4'd3;

reg           iic_start   ;
reg   [3:0]   byte_num    ;
reg   [7:0]   byte1_data  ;	//设备
reg   [7:0]   byte2_data  ;	//地址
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
wire		iic_busy;
wire		iic_done;

reg		[3:0]	gp8403_state;
wire	[11:0]	dac_data_ch0;
wire	[11:0]	dac_data_ch1;
reg		[11:0]	dac_data_ch0_d;
reg		[11:0]	dac_data_ch1_d;

reg  	[31:0]	cnt_init;

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		dac_data_ch0_d <= 0;
		dac_data_ch1_d <= 0;
		gp8403_state <= INIT;
		iic_start <= 0;
		byte_num <= 0;
		byte1_data <= 8'hB0;
		byte2_data <= 0;
		byte3_data <= 0;
		cnt_init <= 0;
	end
	else begin
		
		iic_start <= 0;
		case (gp8403_state)
			INIT : begin
				if (!iic_busy && cnt_init == 100_000_000) begin
					iic_start <= 1;
					byte_num <= 3;
					byte2_data <= 8'h01;
					byte3_data <= 8'h11;
					gp8403_state <= WAIT_INIT;
					cnt_init <= 0;
				end
				else begin
					cnt_init <= cnt_init + 1;
				end
			end

			WAIT_INIT : begin
				if (!iic_busy) begin
					gp8403_state <= VOL_CFG;
					dac_data_ch0_d <= 0;
					dac_data_ch1_d <= 0;
				end
			end

			VOL_CFG : begin
				dac_data_ch0_d <= dac_data_ch0;
				dac_data_ch1_d <= dac_data_ch1;
				if ((dac_data_ch0_d != dac_data_ch0) || (dac_data_ch1_d != dac_data_ch1)) begin
					iic_start <= 1;
					byte_num <= 6;
					byte2_data <= 8'h02;
					byte3_data <= {dac_data_ch0[3:0], 4'd0};
					byte4_data <= dac_data_ch0[11:4];
					byte5_data <= {dac_data_ch1[3:0], 4'd0};
					byte6_data <= dac_data_ch1[11:4];
					gp8403_state <= WAIT_CFG;
				end
			end

			WAIT_CFG : begin
				if (!iic_busy) begin
					gp8403_state <= VOL_CFG;
				end
			end

			default: gp8403_state <= INIT;
		endcase
	end
end


dac_data_calc dac_data_calc_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .dac_vol_ch0                       (dac_ch0_oc               ),
    .dac_vol_ch1                       (dac_ch1_ov               ),

    .dac_data_ch0                      (dac_data_ch0              ),
    .dac_data_ch1                      (dac_data_ch1              ) 
);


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

	.iic_busy	 (iic_busy	 ),
    .iic_done    (iic_done    ),
    .iic_scl     (iic_scl     ),
    .iic_sda	 (iic_sda	 )
);

endmodule
