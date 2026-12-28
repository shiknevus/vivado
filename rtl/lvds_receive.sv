module lvds_receive(
    input                               clk_200m                   ,
    input                               rst_n                      ,
    input                               lvds1_p                    ,
    input                               lvds1_n                    ,
    input                               lvds2_p                    ,
    input                               lvds2_n                    ,
    input                               lvds3_p                    ,
    input                               lvds3_n                    ,
    input                               lvds4_p                    ,
    input                               lvds4_n                    ,

    output                              clk_lvds                   ,//200m
    output reg         [ 131:0]         receive_data               ,
    output reg                          data_valid                  
);

parameter	SYNC_HEAD = 8'hBC;

wire  [63:0]  lvds1_data;
wire  [63:0]  lvds2_data;
wire  [63:0]  lvds3_data;

wire clk_lvds_raw;
wire clk_lvds_delayed;

IBUFDS #(.IOSTANDARD("LVDS")) u_ibufds_clk (
    .I  (lvds4_p),
    .IB (lvds4_n),
    .O  (clk_lvds_raw)
);

// 给 IDELAYCTRL 用原始的、未延迟的时钟
IDELAYCTRL u_idelayctrl (
    .REFCLK (clk_200m),    // 用 clk_lvds_raw，不是 delayed！
    .RST    (~rst_n),
    .RDY    ()
);

// 延迟时钟只给数据采样用
IDELAYE2 #(
    .IDELAY_TYPE("FIXED"),
    .IDELAY_VALUE(8),
    .DELAY_SRC("IDATAIN"),
    .REFCLK_FREQUENCY(200.0),
    .HIGH_PERFORMANCE_MODE("TRUE"),
    .SIGNAL_PATTERN("DATA")    // 注意：虽然叫 DATA，但时钟也可以用
) u_idelay_clk (
    .DATAOUT(clk_lvds_delayed),
    .DATAIN(1'b0),
    .IDATAIN(clk_lvds_raw),
    .C(1'b0),
    .CE(1'b0),
    .INC(1'b0),
    .LD(1'b0),
    .LDPIPEEN(1'b0),
    .REGRST(~rst_n),
    .CNTVALUEIN(5'd0),
    .CNTVALUEOUT(),
    .CINVCTRL(1'b0)
);


lvds_ddr_receive #(
	.IDELAY_VALUE(0)
) lvds_ddr_receive_inst1(
	.clk_lvds		(clk_lvds_delayed		),
    .rst_n			(rst_n			),
    .lvds_p			(lvds1_p		),
    .lvds_n			(lvds1_n		),

    .lvds_data		(lvds1_data)
);

lvds_ddr_receive #(
	.IDELAY_VALUE(0) 
)lvds_ddr_receive_inst2(
	.clk_lvds		(clk_lvds_delayed		),
    .rst_n			(rst_n			),
    .lvds_p			(lvds2_p		),
    .lvds_n			(lvds2_n		),

    .lvds_data		(lvds2_data)
);

lvds_ddr_receive #(
	.IDELAY_VALUE(0) 
) lvds_ddr_receive_inst3(
	.clk_lvds		(clk_lvds_delayed		),
    .rst_n			(rst_n			),
    .lvds_p			(lvds3_p		),
    .lvds_n			(lvds3_n		),

    .lvds_data		(lvds3_data)
);


always @(posedge clk_lvds_delayed or negedge rst_n) begin
    if (!rst_n) begin
        data_valid    <= 1'b0;
        receive_data <= 132'd0;
    end else if (lvds1_data[63:56] == SYNC_HEAD &&
                 lvds2_data[63:56] == SYNC_HEAD &&
                 lvds3_data[63:56] == SYNC_HEAD) begin
        receive_data <= {lvds3_data[43:0], lvds2_data[43:0], lvds1_data[43:0]};
        data_valid    <= 1'b1;
    end else begin
        data_valid <= 1'b0;
    end
end

endmodule