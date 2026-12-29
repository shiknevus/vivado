module pin_ctrl(
    input                               clk_100m                   ,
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
    output             [  13:0]         bank_1A                    ,
    output             [  13:0]         bank_2A                    ,
    output             [  13:0]         bank_3A                    ,
    output             [  13:0]         bank_4A                    ,
    output             [  13:0]         bank_5A                    ,
    output             [  13:0]         bank_6A                    ,
    output             [  13:0]         bank_7A                    ,
    output             [  13:0]         bank_8A                    ,
    output             [  13:0]         bank_9A                    ,
    output             [  13:0]         bank_10A                   ,

    input              [   3:0]         mode_sel                   ,
    input              [ 131:0]         debug_pwr_switch           ,
    input              [ 131:0]         pwr_switch                 ,//开关控制输出
    output reg         [ 131:0]         pwr_status                  //开关状态
);



//注：1、2、65、66、67、68、131、132号PSM模块为400V；共8个
wire	[131:0]		re_pwr_switch;
assign re_pwr_switch = (mode_sel == 5) ? debug_pwr_switch : { pwr_switch[131], pwr_switch[130], 
						pwr_switch[123:118], pwr_switch[114:112], pwr_switch[117:115], pwr_switch[111:62],	//根据实际情况做的改动
						// pwr_switch[123:62], 
						pwr_switch[129], pwr_switch[128], pwr_switch[127], pwr_switch[126], 
						pwr_switch[61:0],
						pwr_switch[125], pwr_switch[124] };


// assign bank_5A  = {re_pwr_switch[13: 0]};
// assign bank_6A  = {re_pwr_switch[27:14]};
// assign bank_9A  = {re_pwr_switch[41:28]};
// assign bank_10A  = {re_pwr_switch[55:42]};
// assign bank_1A  = {re_pwr_switch[69:56]};
// assign bank_2A  = {re_pwr_switch[83:70]};
// assign bank_3A  = {re_pwr_switch[97:84]};
// assign bank_4A = {re_pwr_switch[111: 98]};
// assign bank_7A = {re_pwr_switch[125:112]};
// assign bank_8A = {{8'd0, re_pwr_switch[131:126]}};

assign bank_7A  = {re_pwr_switch[13: 0]};
assign bank_8A  = {re_pwr_switch[27:14]};
assign bank_9A  = {re_pwr_switch[41:28]};
assign bank_10A  = {re_pwr_switch[55:42]};
assign bank_1A  = {re_pwr_switch[69:56]};
assign bank_2A  = {re_pwr_switch[83:70]};
assign bank_5A  = {re_pwr_switch[97:84]};
assign bank_6A = {re_pwr_switch[111: 98]};
assign bank_3A = {re_pwr_switch[125:112]};
assign bank_4A = {{8'd0, re_pwr_switch[131:126]}};


//----------------------------- psm状态接收 ---------------------------------
wire				clk_lvds;
wire	[131:0]		receive_data;
wire				data_valid;


lvds_receive lvds_receive_inst(
    .clk_200m                          (clk_200m                  ),
    .rst_n                             (rst_n                    ),
    .lvds1_p                           (lvds1_p                   ),
    .lvds1_n                           (lvds1_n                   ),
    .lvds2_p                           (lvds2_p                   ),
    .lvds2_n                           (lvds2_n                   ),
    .lvds3_p                           (lvds3_p                   ),
    .lvds3_n                           (lvds3_n                   ),
    .lvds4_p                           (lvds4_p                   ),
    .lvds4_n                           (lvds4_n                   ),

    .clk_lvds                          (clk_lvds                  ),//200m
    .receive_data                      (receive_data              ),
    .data_valid                        (data_valid                ) 
);


reg		[131:0]	pwr_status_r0, pwr_status_r1, pwr_status_r2;
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		pwr_status_r0 <= 0;
		pwr_status_r1 <= 0;
		pwr_status_r2 <= 0;
		pwr_status <= 0;
	end
	else begin
		pwr_status_r0 <= receive_data;
		pwr_status_r1 <= pwr_status_r0;
		pwr_status_r2 <= pwr_status_r1;
		pwr_status <= pwr_status_r2;
	end
end




endmodule
