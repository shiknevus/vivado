module signal_ctrl (
    inout              [  14:0]         DDR_addr                   ,
    inout              [   2:0]         DDR_ba                     ,
    inout                               DDR_cas_n                  ,
    inout                               DDR_ck_n                   ,
    inout                               DDR_ck_p                   ,
    inout                               DDR_cke                    ,
    inout                               DDR_cs_n                   ,
    inout              [   3:0]         DDR_dm                     ,
    inout              [  31:0]         DDR_dq                     ,
    inout              [   3:0]         DDR_dqs_n                  ,
    inout              [   3:0]         DDR_dqs_p                  ,
    inout                               DDR_odt                    ,
    inout                               DDR_ras_n                  ,
    inout                               DDR_reset_n                ,
    inout                               DDR_we_n                   ,
    inout                               FIXED_IO_ddr_vrn           ,
    inout                               FIXED_IO_ddr_vrp           ,
    inout              [  53:0]         FIXED_IO_mio               ,
    inout                               FIXED_IO_ps_clk            ,
    inout                               FIXED_IO_ps_porb           ,
    inout                               FIXED_IO_ps_srstb          ,
    input                               sys_clk_p                  ,
    input                               sys_clk_n                  ,
    output                              clk_100m                   ,
    output                              clk_160m                   ,
	output                              clk_200m                   ,
    output reg                          rst_n                      ,

	output				[31:0]			bram_data[0:199],
	//上位机下发指令
	output								ps_ext_mode_en			   ,//上位机外触发模式的使能
    output                              ps_psm_en                  ,
    output             [   3:0]         mode_sel                   ,
    output                              pid_en                     ,
    output                              oc_detec_cmd               ,//过流功能检测
    output                              fault_clr_cmd              ,//故障清除
    output                              bleed_ctrl_cmd             ,//泄放控制
    output             [  63:0]         trig_interval              ,
    output             [  31:0]         trig_num                   ,
    output             [  31:0]         trig_width                 ,
    output             [  15:0]         dac_ch0_oc                 ,//单位mV
    output             [  15:0]         dac_ch1_ov                 ,
    output             [  31:0]         target_voltage             ,//输出目标电压
    output             [  15:0]         main_pwr_num               ,
    output             [  15:0]         module_int_800v            ,
    output             [  15:0]         module_int_400v            ,
    output             [  31:0]         single_freq                ,//单模块频率
    output             [  31:0]         ramp_data                  ,//斜坡时间设置，单位10us
    output             [   7:0]         pid_kp                     ,//不能设0，初次调试建议从小的值开始
    output             [   7:0]         pid_kd                     ,//不能设0，初次调试建议从小的值开始
    output             [  15:0]         pid_interval               ,//pid调节时间间隔，单位us,默认值10
    output             [ 131:0]         ps_pwr_switch              ,
	output             [ 131:0]         ps_ban_switch              ,//0禁用
    output             [  31:0]         error_confirm              ,//上位机下发故障确认时间
	output              [   7:0]        window_size_cfg            ,// 滑动滤波窗口，最大64
	
	//硬件状态数据上传
    input                               i_enable                   ,//使能/关断信号-z	0有光
    input                               i_bleed_fb                 ,//泄放反馈（IN）	0有光
    input                               i_seq_cmd                  ,//时序指令信号-z	0有光
    input                               i_fault_rst                ,//故障复位-z		0有光
    input                               o_fault                    ,//故障信号-z		0发光
    input                               i_plc_state_fb             ,//PLC状态反馈		1正常
    input                               i_total_fault              ,//总故障			0有光
    input                               i_fire_fault               ,//打火故障			0有光
    input                               i_ov_fault                 ,//过压故障			0有光
    input                               i_oc_fault                 ,//过流故障			0有光
    input                               i_discharge_rod_fault      ,//放电棒故障（IN）	0有光
	//内部数据上传
	input								ramp_busy,
	input								sync_flag,
    input                               n_trig_done                ,//触发完成
    input              [  31:0]         trig_cnt                   ,//触发计数
    input              [  15:0]         adc_filted_ch0             ,
    input              [  15:0]         adc_ch0_vol                ,
    input              [  15:0]         adc_ch1_curr               ,
    input              [ 131:0]         pwr_status                  //开关状态
);

wire                   [  15:0]         ps_module_int_800v         ;
wire                   [  15:0]         ps_module_int_400v         ;
wire                                    m0_close_loop_en           ;
reg                    [  15:0]         cnt_rst_n                  ;
wire                                    ps_rst                     ;
wire                                    mmcm_locked                ;

reg                    [ 131:0]         ps_pwr_switch_t            ;
reg                    [ 131:0]         ps_ban_switch_t            ;

wire                   [  31:0]         sample_cycle1               ;//调节周期
wire                   [  31:0]         sample_cycle2               ;//调节周期
wire                   [  31:0]         sample_cycle3               ;//调节周期
wire                   [  15:0]         limit_delta                ;//动态限幅
wire                   [  15:0]         step_size                  ;//每次增量步长
wire                   [  31:0]         dead_zone1                  ;//死区大小
wire                   [  31:0]         dead_zone2                  ;//死区大小
wire                   [  31:0]         dead_zone3                  ;//死区大小
wire                   [  31:0]         zero_offset                  ;//零点失调时间

assign	ps_pwr_switch = {ps_pwr_switch_t[131:130], ps_pwr_switch_t[67:64], ps_pwr_switch_t[1:0], ps_pwr_switch_t[129:68], ps_pwr_switch_t[63:2]};
assign	ps_ban_switch = {ps_ban_switch_t[131:130], ps_ban_switch_t[67:64], ps_ban_switch_t[1:0], ps_ban_switch_t[129:68], ps_ban_switch_t[63:2]};

//交互接口
wire                   [  31:0]         pl_data0                   ;
wire                   [  31:0]         pl_data1                   ;
wire                   [  31:0]         pl_data2                   ;
wire                   [  31:0]         pl_data3                   ;
wire                   [  31:0]         pl_data4                   ;
wire                   [  31:0]         pl_data5                   ;
wire                   [  31:0]         pl_data6                   ;
wire                   [  31:0]         pl_data7                   ;
wire                   [  31:0]         pl_data8                   ;
wire                   [  31:0]         pl_data9                   ;
wire                   [  31:0]         pl_data10                  ;
wire                   [  31:0]         pl_data11                  ;
wire                   [  31:0]         pl_data12                  ;
wire                   [  31:0]         pl_data13                  ;
wire                   [  31:0]         pl_data14                  ;
wire                   [  31:0]         pl_data15                  ;
wire                   [  31:0]         pl_data16                  ;
wire                   [  31:0]         pl_data17                  ;
wire                   [  31:0]         pl_data18                  ;
wire                   [  31:0]         pl_data19                  ;
wire                   [  31:0]         pl_data20                  ;
wire                   [  31:0]         pl_data21                  ;
wire                   [  31:0]         pl_data22                  ;
wire                   [  31:0]         pl_data23                  ;
wire                   [  31:0]         pl_data24                  ;
wire                   [  31:0]         pl_data25                  ;
wire                   [  31:0]         pl_data26                  ;
wire                   [  31:0]         pl_data27                  ;
wire                   [  31:0]         pl_data28                  ;
wire                   [  31:0]         pl_data29                  ;
wire                   [  31:0]         pl_data30                  ;
wire                   [  31:0]         pl_data31                  ;
wire                   [  31:0]         pl_data32                  ;
wire                   [  31:0]         pl_data33                  ;
wire                   [  31:0]         pl_data34                  ;
wire                   [  31:0]         pl_data35                  ;
wire                   [  31:0]         pl_data36                  ;
wire                   [  31:0]         pl_data37                  ;
wire                   [  31:0]         pl_data38                  ;
wire                   [  31:0]         pl_data39                  ;
wire                   [  31:0]         pl_data40                  ;
wire                   [  31:0]         pl_data41                  ;
wire                   [  31:0]         pl_data42                  ;
wire                   [  31:0]         pl_data43                  ;
wire                   [  31:0]         pl_data44                  ;
wire                   [  31:0]         pl_data45                  ;
wire                   [  31:0]         pl_data46                  ;
wire                   [  31:0]         pl_data47                  ;
wire                   [  31:0]         pl_data48                  ;
wire                   [  31:0]         pl_data49                  ;
wire                   [  31:0]         pl_data50                  ;
wire                   [  31:0]         pl_data51                  ;
wire                   [  31:0]         pl_data52                  ;
wire                   [  31:0]         pl_data53                  ;
wire                   [  31:0]         pl_data54                  ;
wire                   [  31:0]         pl_data55                  ;
wire                   [  31:0]         pl_data56                  ;
wire                   [  31:0]         pl_data57                  ;
wire                   [  31:0]         pl_data58                  ;
wire                   [  31:0]         pl_data59                  ;
wire                   [  31:0]         pl_data60                  ;
wire                   [  31:0]         pl_data61                  ;
wire                   [  31:0]         pl_data62                  ;
wire                   [  31:0]         pl_data63                  ;

wire                   [  31:0]         ps_data0                   ;
wire                   [  31:0]         ps_data1                   ;
wire                   [  31:0]         ps_data2                   ;
wire                   [  31:0]         ps_data3                   ;
wire                   [  31:0]         ps_data4                   ;
wire                   [  31:0]         ps_data5                   ;
wire                   [  31:0]         ps_data6                   ;
wire                   [  31:0]         ps_data7                   ;
wire                   [  31:0]         ps_data8                   ;
wire                   [  31:0]         ps_data9                   ;
wire                   [  31:0]         ps_data10                  ;
wire                   [  31:0]         ps_data11                  ;
wire                   [  31:0]         ps_data12                  ;
wire                   [  31:0]         ps_data13                  ;
wire                   [  31:0]         ps_data14                  ;
wire                   [  31:0]         ps_data15                  ;
wire                   [  31:0]         ps_data16                  ;
wire                   [  31:0]         ps_data17                  ;
wire                   [  31:0]         ps_data18                  ;
wire                   [  31:0]         ps_data19                  ;
wire                   [  31:0]         ps_data20                  ;
wire                   [  31:0]         ps_data21                  ;
wire                   [  31:0]         ps_data22                  ;
wire                   [  31:0]         ps_data23                  ;
wire                   [  31:0]         ps_data24                  ;
wire                   [  31:0]         ps_data25                  ;
wire                   [  31:0]         ps_data26                  ;
wire                   [  31:0]         ps_data27                  ;
wire                   [  31:0]         ps_data28                  ;
wire                   [  31:0]         ps_data29                  ;
wire                   [  31:0]         ps_data30                  ;
wire                   [  31:0]         ps_data31                  ;
wire                   [  31:0]         ps_data32                  ;
wire                   [  31:0]         ps_data33                  ;
wire                   [  31:0]         ps_data34                  ;
wire                   [  31:0]         ps_data35                  ;
wire                   [  31:0]         ps_data36                  ;
wire                   [  31:0]         ps_data37                  ;
wire                   [  31:0]         ps_data38                  ;
wire                   [  31:0]         ps_data39                  ;
wire                   [  31:0]         ps_data40                  ;
wire                   [  31:0]         ps_data41                  ;
wire                   [  31:0]         ps_data42                  ;
wire                   [  31:0]         ps_data43                  ;
wire                   [  31:0]         ps_data44                  ;
wire                   [  31:0]         ps_data45                  ;
wire                   [  31:0]         ps_data46                  ;
wire                   [  31:0]         ps_data47                  ;
wire                   [  31:0]         ps_data48                  ;
wire                   [  31:0]         ps_data49                  ;
wire                   [  31:0]         ps_data50                  ;
wire                   [  31:0]         ps_data51                  ;
wire                   [  31:0]         ps_data52                  ;
wire                   [  31:0]         ps_data53                  ;
wire                   [  31:0]         ps_data54                  ;
wire                   [  31:0]         ps_data55                  ;
wire                   [  31:0]         ps_data56                  ;
wire                   [  31:0]         ps_data57                  ;
wire                   [  31:0]         ps_data58                  ;
wire                   [  31:0]         ps_data59                  ;
wire                   [  31:0]         ps_data60                  ;
wire                   [  31:0]         ps_data61                  ;
wire                   [  31:0]         ps_data62                  ;
wire                   [  31:0]         ps_data63                  ;

//BRAM接口
wire                   [  31:0]         BRAM_PORTB_0_addr          ;
wire                   [  31:0]         BRAM_PORTB_0_din           ;
wire                   [  31:0]         BRAM_PORTB_0_dout          ;
wire                                    BRAM_PORTB_0_en            ;
wire                                    BRAM_PORTB_0_rst           ;
wire                   [   3:0]         BRAM_PORTB_0_we            ;



system_wrapper system_wrapper_inst(
    .BRAM_PORTB_0_addr                 (BRAM_PORTB_0_addr         ),
    .BRAM_PORTB_0_clk                  (clk_100m                  ),
    .BRAM_PORTB_0_din                  (BRAM_PORTB_0_din          ),
    .BRAM_PORTB_0_dout                 (BRAM_PORTB_0_dout         ),
    .BRAM_PORTB_0_en                   (BRAM_PORTB_0_en           ),
    .BRAM_PORTB_0_rst                  (BRAM_PORTB_0_rst          ),
    .BRAM_PORTB_0_we                   (BRAM_PORTB_0_we           ),
    .DDR_addr                          (DDR_addr                  ),
    .DDR_ba                            (DDR_ba                    ),
    .DDR_cas_n                         (DDR_cas_n                 ),
    .DDR_ck_n                          (DDR_ck_n                  ),
    .DDR_ck_p                          (DDR_ck_p                  ),
    .DDR_cke                           (DDR_cke                   ),
    .DDR_cs_n                          (DDR_cs_n                  ),
    .DDR_dm                            (DDR_dm                    ),
    .DDR_dq                            (DDR_dq                    ),
    .DDR_dqs_n                         (DDR_dqs_n                 ),
    .DDR_dqs_p                         (DDR_dqs_p                 ),
    .DDR_odt                           (DDR_odt                   ),
    .DDR_ras_n                         (DDR_ras_n                 ),
    .DDR_reset_n                       (DDR_reset_n               ),
    .DDR_we_n                          (DDR_we_n                  ),

    .FIXED_IO_ddr_vrn                  (FIXED_IO_ddr_vrn          ),
    .FIXED_IO_ddr_vrp                  (FIXED_IO_ddr_vrp          ),
    .FIXED_IO_mio                      (FIXED_IO_mio              ),
    .FIXED_IO_ps_clk                   (FIXED_IO_ps_clk           ),
    .FIXED_IO_ps_porb                  (FIXED_IO_ps_porb          ),
    .FIXED_IO_ps_srstb                 (FIXED_IO_ps_srstb         ),
    .UART_0_rxd                        (1                         ),
    .UART_0_txd                        (                          ),
	.UART_1_rxd                        (1                         ),
    .UART_1_txd                        (                          ),
    .pl_clk_100m                          (clk_100m                  ),
    .pl_rst_n                        (rst_n                ),

    .pl_data0_0                        (pl_data0                  ),
    .pl_data1_0                        (pl_data1                  ),
    .pl_data2_0                        (pl_data2                  ),
    .pl_data3_0                        (pl_data3                  ),
    .pl_data4_0                        (pl_data4                  ),
    .pl_data5_0                        (pl_data5                  ),
    .pl_data6_0                        (pl_data6                  ),
    .pl_data7_0                        (pl_data7                  ),
    .pl_data8_0                        (pl_data8                  ),
    .pl_data9_0                        (pl_data9                  ),
    .pl_data10_0                       (pl_data10                 ),
    .pl_data11_0                       (pl_data11                 ),
    .pl_data12_0                       (pl_data12                 ),
    .pl_data13_0                       (pl_data13                 ),
    .pl_data14_0                       (pl_data14                 ),
    .pl_data15_0                       (pl_data15                 ),
	.pl_data16_0                       (pl_data16                 ),
	.pl_data17_0                       (pl_data17                 ),
	.pl_data18_0                       (pl_data18                 ),
	.pl_data19_0                       (pl_data19                 ),
	.pl_data20_0                       (pl_data20                 ),
    .pl_data21_0                       (pl_data21                 ),
    .pl_data22_0                       (pl_data22                 ),
    .pl_data23_0                       (pl_data23                 ),
    .pl_data24_0                       (pl_data24                 ),
    .pl_data25_0                       (pl_data25                 ),
	.pl_data26_0                       (pl_data26                 ),
	.pl_data27_0                       (pl_data27                 ),
	.pl_data28_0                       (pl_data28                 ),
	.pl_data29_0                       (pl_data29                 ),
	.pl_data30_0                       (pl_data30                 ),
    .pl_data31_0                       (pl_data31                 ),
    .pl_data32_0                       (pl_data32                 ),
    .pl_data33_0                       (pl_data33                 ),
    .pl_data34_0                       (pl_data34                 ),
    .pl_data35_0                       (pl_data35                 ),
	.pl_data36_0                       (pl_data36                 ),
	.pl_data37_0                       (pl_data37                 ),
	.pl_data38_0                       (pl_data38                 ),
	.pl_data39_0                       (pl_data39                 ),
	.pl_data40_0                       (pl_data40                 ),
    .pl_data41_0                       (pl_data41                 ),
    .pl_data42_0                       (pl_data42                 ),
    .pl_data43_0                       (pl_data43                 ),
    .pl_data44_0                       (pl_data44                 ),
    .pl_data45_0                       (pl_data45                 ),
	.pl_data46_0                       (pl_data46                 ),
	.pl_data47_0                       (pl_data47                 ),
	.pl_data48_0                       (pl_data48                 ),
	.pl_data49_0                       (pl_data49                 ),
	.pl_data50_0                       (pl_data50                 ),
    .pl_data51_0                       (pl_data51                 ),
    .pl_data52_0                       (pl_data52                 ),
    .pl_data53_0                       (pl_data53                 ),
    .pl_data54_0                       (pl_data54                 ),
    .pl_data55_0                       (pl_data55                 ),
	.pl_data56_0                       (pl_data56                 ),
	.pl_data57_0                       (pl_data57                 ),
	.pl_data58_0                       (pl_data58                 ),
	.pl_data59_0                       (pl_data59                 ),
	.pl_data60_0                       (pl_data60                 ),
    .pl_data61_0                       (pl_data61                 ),
    .pl_data62_0                       (pl_data62                 ),
    .pl_data63_0                       (pl_data63                 ),
	
    .ps_data0_0                        (ps_data0                  ),
    .ps_data1_0                        (ps_data1                  ),
    .ps_data2_0                        (ps_data2                  ),
    .ps_data3_0                        (ps_data3                  ),
    .ps_data4_0                        (ps_data4                  ),
    .ps_data5_0                        (ps_data5                  ),
    .ps_data6_0                        (ps_data6                  ),
    .ps_data7_0                        (ps_data7                  ),
    .ps_data8_0                        (ps_data8                  ),
    .ps_data9_0                        (ps_data9                  ),
    .ps_data10_0                       (ps_data10                 ),
    .ps_data11_0                       (ps_data11                 ),
    .ps_data12_0                       (ps_data12                 ),
    .ps_data13_0                       (ps_data13                 ),
    .ps_data14_0                       (ps_data14                 ),
    .ps_data15_0                       (ps_data15                 ),
	.ps_data16_0                       (ps_data16                 ),
	.ps_data17_0                       (ps_data17                 ),
	.ps_data18_0                       (ps_data18                 ),
	.ps_data19_0                       (ps_data19                 ),
	.ps_data20_0                       (ps_data20                 ),
    .ps_data21_0                       (ps_data21                 ),
    .ps_data22_0                       (ps_data22                 ),
    .ps_data23_0                       (ps_data23                 ),
    .ps_data24_0                       (ps_data24                 ),
    .ps_data25_0                       (ps_data25                 ),
	.ps_data26_0                       (ps_data26                 ),
	.ps_data27_0                       (ps_data27                 ),
	.ps_data28_0                       (ps_data28                 ),
	.ps_data29_0                       (ps_data29                 ),
	.ps_data30_0                       (ps_data30                 ),
    .ps_data31_0                       (ps_data31                 ),
    .ps_data32_0                       (ps_data32                 ),
    .ps_data33_0                       (ps_data33                 ),
    .ps_data34_0                       (ps_data34                 ),
    .ps_data35_0                       (ps_data35                 ),
	.ps_data36_0                       (ps_data36                 ),
	.ps_data37_0                       (ps_data37                 ),
	.ps_data38_0                       (ps_data38                 ),
	.ps_data39_0                       (ps_data39                 ),
	.ps_data40_0                       (ps_data40                 ),
    .ps_data41_0                       (ps_data41                 ),
    .ps_data42_0                       (ps_data42                 ),
    .ps_data43_0                       (ps_data43                 ),
    .ps_data44_0                       (ps_data44                 ),
    .ps_data45_0                       (ps_data45                 ),
	.ps_data46_0                       (ps_data46                 ),
	.ps_data47_0                       (ps_data47                 ),
	.ps_data48_0                       (ps_data48                 ),
	.ps_data49_0                       (ps_data49                 ),
	.ps_data50_0                       (ps_data50                 ),
    .ps_data51_0                       (ps_data51                 ),
    .ps_data52_0                       (ps_data52                 ),
    .ps_data53_0                       (ps_data53                 ),
    .ps_data54_0                       (ps_data54                 ),
    .ps_data55_0                       (ps_data55                 ),
	.ps_data56_0                       (ps_data56                 ),
	.ps_data57_0                       (ps_data57                 ),
	.ps_data58_0                       (ps_data58                 ),
	.ps_data59_0                       (ps_data59                 ),
	.ps_data60_0                       (ps_data60                 ),
    .ps_data61_0                       (ps_data61                 ),
    .ps_data62_0                       (ps_data62                 ),
    .ps_data63_0                       (ps_data63                 )
);

clk_wiz_0 clk_wiz_0_inst
 (
  // Clock out ports
  .clk_100m(clk_100m),     // output clk_100m
  .clk_160m(clk_160m),     // output clk_160m
  .clk_200m(clk_200m),
  // Status and control signals
  .locked(mmcm_locked),       // output locked
 // Clock in ports
  .clk_in1_p(sys_clk_p),    // input clk_in1_p
  .clk_in1_n(sys_clk_n)
);    // input clk_in1_n

always @(posedge clk_100m or negedge mmcm_locked) begin
    if (!mmcm_locked) begin
        cnt_rst_n <= 16'hffff;
        rst_n <= 0;
    end
    else if (ps_rst) begin
        cnt_rst_n <= 16'hffff;
        rst_n <= 0;
    end
    else if (cnt_rst_n) begin
        cnt_rst_n <= cnt_rst_n - 1;
        rst_n <= 0;
    end
    else begin
        cnt_rst_n <= cnt_rst_n;
        rst_n <= 1;
    end
end

//-----------------------------------数据接收------------------------------
//接收控制信号
assign	ps_rst				= ps_data0[0];
assign	ps_psm_en			= ps_data0[1];
assign	mode_sel			= ps_data0[5:2];
assign	pid_en				= ps_data0[6];
assign	oc_detec_cmd  		= ps_data0[7];
assign	fault_clr_cmd 		= ps_data0[8];
assign	bleed_ctrl_cmd		= ps_data0[9];
assign	m0_close_loop_en	= ps_data0[10];
assign  ps_ext_mode_en      = ps_data0[11];

assign	trig_interval = {ps_data2, ps_data1};
assign	trig_num = ps_data3;
assign	trig_width = ps_data4;
assign	{dac_ch0_oc, dac_ch1_ov} = ps_data5;
assign	target_voltage = ps_data6;
assign	main_pwr_num = ps_data7[15:0];
assign	{ps_module_int_800v, ps_module_int_400v} = ps_data8;
assign	single_freq = ps_data9;
assign	ramp_data = ps_data10;
assign	{pid_interval, pid_kp, pid_ki} = ps_data11;
assign	{step_size, limit_delta} = ps_data12;
assign	sample_cycle1 = ps_data13;
assign	sample_cycle2 = ps_data14;
assign	sample_cycle3 = ps_data15;
assign	dead_zone1 = ps_data16;
assign	dead_zone2 = ps_data17;
assign	dead_zone3 = ps_data18;
assign	zero_offset = ps_data19;
assign	error_confirm = ps_data20;
assign  window_size_cfg = ps_data21[7:0];


assign	ps_pwr_switch_t[131:128] = ps_data22[3:0];
assign	ps_pwr_switch_t[127:96] = ps_data23;
assign	ps_pwr_switch_t[95:64] = ps_data24;
assign	ps_pwr_switch_t[63:32] = ps_data25;
assign	ps_pwr_switch_t[31:0] = ps_data26;

assign	ps_ban_switch_t[131:128] = ps_data27[3:0];
assign	ps_ban_switch_t[127:96] = ps_data28;
assign	ps_ban_switch_t[95:64] = ps_data29;
assign	ps_ban_switch_t[63:32] = ps_data30;
assign	ps_ban_switch_t[31:0] = ps_data31;

//-----------------------------------数据发送-----------------------------  
assign pl_data0 = {8'h00, 8'h26, 8'h04, 8'h28};
assign pl_data1 = {sync_flag, n_trig_done,
					i_discharge_rod_fault, i_oc_fault, i_ov_fault, i_fire_fault, 
				   i_total_fault, i_plc_state_fb, o_fault, i_fault_rst, 
				   i_seq_cmd, i_bleed_fb, i_enable};
               
assign pl_data2 = {adc_ch0_vol, adc_ch1_curr};
assign pl_data3 = {28'd0, pwr_status[131:128]};
assign pl_data4 = pwr_status[127:96];
assign pl_data5 = pwr_status[95:64];
assign pl_data6 = pwr_status[63:32];
assign pl_data7 = pwr_status[31:0];   
assign pl_data8 = trig_cnt; 


/**********************************************************************
							BRAM取数据
**********************************************************************/

bram_ctrl #(
    .READ_NUM                          (200                       ) 
)(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .BRAM_PORTB_0_addr                 (BRAM_PORTB_0_addr         ),
    .BRAM_PORTB_0_din                  (BRAM_PORTB_0_din          ),
    .BRAM_PORTB_0_dout                 (BRAM_PORTB_0_dout         ),
    .BRAM_PORTB_0_en                   (BRAM_PORTB_0_en           ),
    .BRAM_PORTB_0_rst                  (BRAM_PORTB_0_rst          ),
    .BRAM_PORTB_0_we                   (BRAM_PORTB_0_we           ),

    .bram_data                         (bram_data                 ) 
);

adc_data_map adc_data_map_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .ramp_busy                         (ramp_busy                 ),
    .sync_flag                         (sync_flag                 ),
    .m0_close_loop_en                  (m0_close_loop_en          ),
    .ps_module_int_800v                (ps_module_int_800v        ),
    .ps_module_int_400v                (ps_module_int_400v        ),
    .adc_data                          (adc_filted_ch0            ),
    .target_voltage                    (target_voltage            ),
    .sample_cycle1                      (sample_cycle1              ),//调节周期
	.sample_cycle2                      (sample_cycle2              ),//调节周期
	.sample_cycle3                      (sample_cycle3              ),//调节周期
    .limit_delta                       (limit_delta               ),//动态限幅
    .step_size                         (step_size                 ),//每次增量步长
    .dead_zone1                         (dead_zone1                 ),//死区大小
	.dead_zone2                         (dead_zone2                 ),//死区大小
	.dead_zone3                         (dead_zone3                 ),//死区大小
	.zero_offset(zero_offset),

    .module_int_800v                   (module_int_800v           ),
    .module_int_400v                   (module_int_400v           ) 

);
endmodule