module zb_26_y006 (
    input                               sys_clk_p                  ,
    input                               sys_clk_n                  ,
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

    input                               lvds1_p                    ,
    input                               lvds1_n                    ,
    input                               lvds2_p                    ,
    input                               lvds2_n                    ,
    input                               lvds3_p                    ,
    input                               lvds3_n                    ,
    input                               lvds4_p                    ,
    input                               lvds4_n                    ,
	//信号保护板
    output                              iic_scl                    ,
    inout                               iic_sda                    ,
    output                              spi_sclk                   ,
    output                              spi_mosi                   ,
    input                               spi_miso                   ,
    output                              spi_cs_n                   ,
    (* mark_debug = "true" *)input                               i_enable                   ,//使能/关断信号-z	0有光
    input                               i_bleed_fb                 ,//泄放反馈（IN）	0有光
    (* mark_debug = "true" *)input                               i_seq_cmd                  ,//时序指令信号-z	0有光
    output                              o_reset                    ,//复位 				0发光
    (* mark_debug = "true" *)input                               i_fault_rst                ,//故障复位-z		0有光
    output                              o_oc_detec                 ,//过流功能检测		0发光
    output                              o_state_back               ,//状态回令-z		0发光
    output                              o_backup1                  ,//备份1（OUT）		0发光
    output                              o_fault                    ,//故障信号-z		0发光
    output                              o_bleed_ctrl               ,//泄放控制（OUT）	1发光
    input                               i_backup1_z                ,//备份1入-z			0有光,
    output                              o_backup1_out_z            ,//备份1（OUT）-z	0发光
    output                              o_plc_en                   ,//PLC使能			0使能
    input                               i_plc_state_fb             ,//PLC状态反馈		1正常
    input                               i_total_fault              ,//总故障			0有光
    input                               i_fire_fault               ,//打火故障			0有光
    input                               i_ov_fault                 ,//过压故障			0有光
    input                               i_oc_fault                 ,//过流故障			0有光
    input                               i_backup1                  ,//备份1（IN）		0有光
    input                               i_discharge_rod_fault       //放电棒故障（IN）	0有光
 
    
);

wire                                    clk_100m                   ;//100M
wire                                    clk_160m                   ;
wire                                    clk_200m                   ;
wire                                    rst_n                      ;

//上位机寄存器
wire                                    ps_ext_mode_en             ;//上位机外触发模式的使能
(* mark_debug = "true" *)wire                                    ps_psm_en                  ;
wire [3:0]    mode_sel;
(* mark_debug = "true" *)wire        [  31:0]         target_voltage;
wire                   [  63:0]         trig_interval              ;
wire                   [  31:0]         trig_num                   ;
wire                   [  31:0]         trig_width                 ;
wire                   [  15:0]         dac_ch0_oc                 ;//单位mV
wire                   [  15:0]         dac_ch1_ov                 ;
wire                                    oc_detec_cmd               ;//过流功能检测
wire                                    fault_clr_cmd              ;//故障清除
wire                                    bleed_ctrl_cmd             ;//泄放控制
wire  					[15:0]		adc_filted_ch0;
wire			adc_filted_ch0_valid;
wire                   [  15:0]         adc_ch0_vol                ;
wire                   [  15:0]         adc_ch1_curr               ;
wire                   [ 131:0]         ps_pwr_switch;
wire                   [ 131:0]         ps_ban_switch              ;//0禁用
wire     [  15:0]         main_pwr_num  ;
wire  [  15:0]         module_int_800v               ;
wire  [  15:0]         module_int_400v            ;
wire     [  31:0]         single_freq       ;
wire     [  31:0]         ramp_data         ;
wire                                    n_trig_done                ;
wire                   [  31:0]         trig_cnt                   ;
wire    [   7:0]         window_size_cfg            ;// 滑动滤波窗口，最大64
//内部寄存器
(* mark_debug = "true" *)wire                   [ 131:0]         pwr_switch                 ;
wire                   [ 131:0]         debug_pwr_switch                 ;
wire                   [ 131:0]         pwr_status                 ;
wire    plc_state_fb         ;
wire    discharge_rod_fault  ;
wire    total_fault          ;
wire    bleed_fb             ;
wire    fire_fault           ;
(* mark_debug = "true" *)wire                                    pl_psm_en                  ;
wire                                    sync_flag                  ;
//其它
wire									ramp_busy;
wire                                    map_ready                  ;
wire   [31:0]      bram_data [0:199];


pin_ctrl pin_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .clk_200m                          (clk_200m                  ),
    .rst_n                             (rst_n                     ),
    .lvds1_p                           (lvds1_p                   ),
    .lvds1_n                           (lvds1_n                   ),
    .lvds2_p                           (lvds2_p                   ),
    .lvds2_n                           (lvds2_n                   ),
    .lvds3_p                           (lvds3_p                   ),
    .lvds3_n                           (lvds3_n                   ),
    .lvds4_p                           (lvds4_p                   ),
    .lvds4_n                           (lvds4_n                   ),
    .bank_1A                           (bank_1A                   ),
    .bank_2A                           (bank_2A                   ),
    .bank_3A                           (bank_3A                   ),
    .bank_4A                           (bank_4A                   ),
    .bank_5A                           (bank_5A                   ),
    .bank_6A                           (bank_6A                   ),
    .bank_7A                           (bank_7A                   ),
    .bank_8A                           (bank_8A                   ),
    .bank_9A                           (bank_9A                   ),
    .bank_10A                          (bank_10A                  ),

    .mode_sel                          (mode_sel                  ),
    .debug_pwr_switch                  (debug_pwr_switch          ),
    .pwr_switch                        (pwr_switch                ),//开关控制输出
    .pwr_status                        (pwr_status                ) //开关状态
);


signal_ctrl signal_ctrl_inst(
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
    .sys_clk_p                         (sys_clk_p                 ),
    .sys_clk_n                         (sys_clk_n                 ),
    .clk_100m                          (clk_100m                  ),
    .clk_160m                          (clk_160m                  ),
    .clk_200m                          (clk_200m                  ),
    .rst_n                             (rst_n                     ),

    .bram_data                         (bram_data                 ),
	//上位机下发指令
    .ps_ext_mode_en                    (ps_ext_mode_en            ),//上位机外触发模式的使能
    .ps_psm_en                         (ps_psm_en                 ),
    .mode_sel                          (mode_sel                  ),
    .pid_en                            (pid_en                    ),
    .oc_detec_cmd                      (oc_detec_cmd              ),//过流功能检测
    .fault_clr_cmd                     (fault_clr_cmd             ),//故障清除
    .bleed_ctrl_cmd                    (bleed_ctrl_cmd            ),//泄放控制
    .trig_interval                     (trig_interval             ),
    .trig_num                          (trig_num                  ),
    .trig_width                        (trig_width                ),
    .dac_ch0_oc                        (dac_ch0_oc                ),//单位mV
    .dac_ch1_ov                        (dac_ch1_ov                ),
    .target_voltage                    (target_voltage            ),//输出目标电压
    .main_pwr_num                      (main_pwr_num              ),
    .module_int_800v                   (module_int_800v           ),
    .module_int_400v                   (module_int_400v           ),
    .single_freq                       (single_freq               ),//单模块频率
    .ramp_data                         (ramp_data                 ),//斜坡时间设置，单位10us
    .pid_kp                            (pid_kp                    ),//不能设0，初次调试建议从小的值开始
    .pid_kd                            (pid_kd                    ),//不能设0，初次调试建议从小的值开始
    .pid_interval                      (pid_interval              ),//pid调节时间间隔，单位us,默认值10
    .ps_pwr_switch                     (ps_pwr_switch             ),
	.ps_ban_switch(ps_ban_switch),
	.window_size_cfg            (window_size_cfg),// 滑动滤波窗口，最大64
	
	//硬件状态数据上传
    .i_enable                          (i_enable                  ),//使能/关断信号-z	0有光
    .i_bleed_fb                        (bleed_fb                  ),//泄放反馈（IN）	0有光
    .i_seq_cmd                         (i_seq_cmd                 ),//时序指令信号-z	0有光
    .i_fault_rst                       (i_fault_rst               ),//故障复位-z		0有光
    .o_fault                           (o_fault                   ),//故障信号-z		0发光
    .i_plc_state_fb                    (plc_state_fb              ),//PLC状态反馈		1正常
    .i_total_fault                     (total_fault               ),//总故障			0有光
    .i_fire_fault                      (fire_fault                ),//打火故障			0有光
    .i_ov_fault                        (i_ov_fault                ),//过压故障			0有光
    .i_oc_fault                        (i_oc_fault                ),//过流故障			0有光
    .i_discharge_rod_fault             (discharge_rod_fault       ),//放电棒故障（IN）	0有光
	//内部数据上传
	.ramp_busy(ramp_busy),
	.sync_flag(sync_flag),
    .n_trig_done                       (n_trig_done               ),
    .trig_cnt                          (trig_cnt                  ),
	.adc_filted_ch0                    (adc_filted_ch0            ),//adc电压通道实际电压值，单位mv
    .adc_ch0_vol                       (adc_ch0_vol               ),
    .adc_ch1_curr                      (adc_ch1_curr              ),
    .pwr_status                        (pwr_status                ) //开关状态
);



protect_ctrl protect_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .mode_sel                          (mode_sel                  ),
	//硬件接口
    .i_enable                          (i_enable                  ),//使能/关断信号-z	0有光
    .i_bleed_fb                        (i_bleed_fb                ),//泄放反馈（IN）	0有光
    .o_reset                           (o_reset                   ),//复位 				0发光
    .i_fault_rst                       (i_fault_rst               ),//故障复位-z		0有光
    .o_oc_detec                        (o_oc_detec                ),//过流功能检测		0发光
    .o_state_back                      (o_state_back              ),//状态回令-z		0发光
    .o_backup1                         (o_backup1                 ),//备份1（OUT）		0发光
    .o_fault                           (o_fault                   ),//故障信号-z		0发光
    .o_bleed_ctrl                      (o_bleed_ctrl              ),//泄放控制（OUT）	0发光
    .i_backup1_z                       (i_backup1_z               ),//备份1入-z			0有光
    .o_backup1_out_z                   (o_backup1_out_z           ),//备份1（OUT）-z	0发光
    .o_plc_en                          (o_plc_en                  ),//PLC使能			0使能
    .i_plc_state_fb                    (i_plc_state_fb            ),//PLC状态反馈		1正常
    .i_total_fault                     (i_total_fault             ),//总故障			0有光
    .i_fire_fault                      (i_fire_fault              ),//打火故障			0有光
    .i_ov_fault                        (i_ov_fault                ),//过压故障			0有光
    .i_oc_fault                        (i_oc_fault                ),//过流故障			0有光
    .i_backup1                         (i_backup1                 ),//备份1（IN）		0有光
    .i_discharge_rod_fault             (i_discharge_rod_fault     ),//放电棒故障（IN）	0有光
	//上位机交互
    .oc_detec_cmd                      (oc_detec_cmd              ),//过流功能检测
    .fault_clr_cmd                     (fault_clr_cmd             ),//故障清除
    .bleed_ctrl_cmd                    (bleed_ctrl_cmd            ),//泄放控制
    .ps_psm_en                         (ps_psm_en                 ),
    .sync_flag                         (sync_flag                 ),

    .plc_state_fb                      (plc_state_fb              ),
    .discharge_rod_fault               (discharge_rod_fault       ),
    .total_fault                       (total_fault               ),
    .bleed_fb                          (bleed_fb                  ),
    .fire_fault                        (fire_fault                ),
    .pl_psm_en                         (pl_psm_en                 ),

    .target_voltage                    (target_voltage            ),
    .adc_ch0_vol                       (adc_ch0_vol               )
);

vi_monitor vi_monitor_inst(
    .clk_100m                          (clk_100m                  ),
    .clk_160m                          (clk_160m                  ),
    .rst_n                             (rst_n                     ),
    .pl_psm_en                         (pl_psm_en                 ),
    .ps_psm_en                         (ps_psm_en                 ),
    .sync_flag                         (sync_flag                 ),
    .dac_ch0_oc                        (dac_ch0_oc                ),
    .dac_ch1_ov                        (dac_ch1_ov                ),
	.window_size_cfg                    (window_size_cfg),// 滑动滤波窗口，最大64

    .iic_scl                           (iic_scl                   ),
    .iic_sda                           (iic_sda                   ),
    .spi_miso                          (spi_miso                  ),
    .spi_cs_n                          (spi_cs_n                  ),
    .spi_sclk                          (spi_sclk                  ),
    .spi_mosi                          (spi_mosi                  ),
	.adc_filted_ch0                     (adc_filted_ch0),
	.adc_filted_ch0_valid               (adc_filted_ch0_valid),
    .adc_ch0_vol                       (adc_ch0_vol               ),//电压采样
    .adc_ch1_curr                      (adc_ch1_curr              ) //电流采样
);

sync_ctrl sync_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .mode_sel                          (mode_sel                  ),//0：内触发脉冲模式  1：内触发直流pwm模式  2：内触发脉冲pwm模式	3：点动模式	4：外触发脉冲模式
	.ps_ext_mode_en                    (ps_ext_mode_en            ),//上位机外触发模式的使能
    .pl_psm_en                         (pl_psm_en                 ),//软件开使能
    .ps_psm_en                         (ps_psm_en                 ),//硬件使能
    .trig_interval                     (trig_interval             ),//触发间隔
    .trig_num                          (trig_num                  ),//触发次数
    .trig_width                        (trig_width                ),//触发脉宽
    .i_seq_cmd                         (i_seq_cmd                 ),//时序指令
    
    .n_trig_done                       (n_trig_done               ),
    .trig_cnt                          (trig_cnt                  ),
    .sync_flag                         (sync_flag                 ) 
);


wire                   [ 132:0]         pwr_status_t               ;
assign pwr_status_t = {pwr_status[131:130], pwr_status[67:64], pwr_status[1:0], pwr_status[129:68], pwr_status[63:2]};
psm_ctrl psm_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .pid_en                            (pid_en                    ),
    .pid_kp                            (pid_kp                    ),//不能设0，初次调试建议从小的值开始
    .pid_kd                            (pid_kd                    ),//不能设0，初次调试建议从小的值开始
    .pid_interval                      (pid_interval              ),//pid调节时间间隔，单位us,默认值10
    .adc_filted_ch0                    (adc_filted_ch0            ),//adc电压通道实际电压值，单位mv
    .sync_flag                         (sync_flag                 ),
    .target_voltage                    (target_voltage            ),
    .pwr_status                        (pwr_status_t & ps_ban_switch              ),//模块健康状态
    .main_pwr_num                      (main_pwr_num              ),
    .single_freq                       (single_freq               ),//默认值1，对应轮询频率1M, 轮询频率f=1_000_000 / data
    .ramp_data                         (ramp_data                 ),
    .mode_sel                          (mode_sel                  ),
    .module_int_800v                   (module_int_800v           ),
    .module_int_400v                   (module_int_400v           ),
    .ps_pwr_switch                     (ps_pwr_switch             ),//点动模式开启模块

	.ramp_busy(ramp_busy),
    .map_ready                         (map_ready                 ),
    .pwr_switch                        (pwr_switch                ) 
);


debug_mode_ctrl debug_mode_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .mode_sel                          (mode_sel                  ),
    .sync_flag                         (sync_flag                 ),
    .bram_data                         (bram_data                 ),

    .debug_pwr_switch                  (debug_pwr_switch          ) 
);

	
endmodule