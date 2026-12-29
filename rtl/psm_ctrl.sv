/*
仿真通过    2026.4.21    luhaiyang
*/
module psm_ctrl (
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input                               pid_en                     ,
    input              [   7:0]         pid_kp                     ,//不能设0，初次调试建议从小的值开始
    input              [   7:0]         pid_kd                     ,//不能设0，初次调试建议从小的值开始
    input              [  15:0]         pid_interval               ,//pid调节时间间隔，单位us,默认值10
    input              [  15:0]         adc_filted_ch0             ,//adc电压通道实际电压值，单位mv
    input                               sync_flag                  ,
    input              [  31:0]         target_voltage             ,
    input              [ 131:0]         pwr_status                 ,//模块健康状态
    input              [  15:0]         main_pwr_num               ,
    input              [  31:0]         single_freq                ,//默认值1，对应轮询频率1M, 轮询频率f=1_000_000 / data
    input              [  31:0]         ramp_data                  ,//斜坡时间设置，单位10us
    input              [   3:0]         mode_sel                   ,//0：脉冲模式  1：直流pwm模式  2：脉冲pwm模式	3：点动模式
    input              [  15:0]         module_int_800v            ,
    input              [  15:0]         module_int_400v            ,
    input              [ 131:0]         ps_pwr_switch              ,//点动模式开启模块

    output                              ramp_busy                  ,
    output                              map_ready                  ,
    output             [ 131:0]         pwr_switch                  
);

wire                                    rotate_enable              ;
wire                   [  131:0]         pwr_map                    ;

wire                   [  31:0]         pid_data                   ;
wire                                    pid_data_valid             ;
wire                   [  131:0]         ramp_switch_states         ;

wire                                    rotate_done                ;
wire                   [  131:0]         rotate_switch_states       ;

wire                   [  31:0]         quotient                   ;
wire                   [  15:0]         remainder                  ;
wire                                    div_pid_valid              ;
wire                                    div_ramp_valid             ;
reg                    [  31:0]         target_vol                 ;
wire                   [   7:0]         skip_idx                   ;

wire                   [  131:0]         mode0_switch_states        ;

wire                   [  31:0]         pwm_clcle_data             ;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        target_vol <= 0;
    end
    else if (sync_flag) begin
        target_vol <= target_voltage;
    end
    else begin
        target_vol <= 0;
    end
end


pwr_map_ctrl pwr_map_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .pwr_status                        (pwr_status                ),
    .main_pwr_num                      (main_pwr_num              ),
	
    .map_ready                         (map_ready                 ),
    .pwr_map                           (pwr_map                   ) 
);



// close_loop_ctrl close_loop_ctrl_inst(
//     .clk_100m                          (clk_100m                  ),
//     .rst_n                             (rst_n                     ),
//     .adc_vol_data                      (adc_filted_ch0            ),//adc电压通道实际电压值，单位mv
//     .target_vol                        (target_vol                ),
//     .rotate_enable                     (rotate_enable             ),
	
//     .pid_data_valid                    (pid_data_valid            ),
//     .pid_data                          (pid_data                  ) 
// );

// //根据电压值算出整数和小数
// div_top div_top_inst(
//     .clk_100m                          (clk_100m                  ),
//     .rst_n                             (rst_n                     ),
//     .target_vol                        (target_vol                ),//目标电压
//     .pid_data                          (pid_data                  ),//PID输出电压
//     .pid_data_valid                    (pid_data_valid            ),
	

//     .quotient                          (quotient                  ),
//     .remainder                         (remainder                 ),//余数
//     .div_pid_valid                     (div_pid_valid             ),//pid输出数据有效
//     .div_ramp_valid                    (div_ramp_valid            ) //手动改变数据有效
// );

// freq_ctrl freq_ctrl_inst(
//     .clk_100m                          (clk_100m                  ),
//     .rst_n                             (rst_n                     ),
//     .single_freq                       (single_freq               ),
//     .pwr_map                           (pwr_map                   ),

//     .pwm_clcle_data                    (pwm_clcle_data            ) 
// );


// psm_pwm psm_pwm_inst(
//     .clk_100m                          (clk_100m                  ),
//     .rst_n                             (rst_n                     ),
//     .sync_flag                         (sync_flag                 ),
//     .mode_sel                          (mode_sel                  ),
//     .rotate_enable                     (rotate_enable             ),
//     .quotient                          (quotient                  ),//整数
//     .remainder                         (remainder                 ),//余数
//     .pwr_map                           (pwr_map                   ),
//     .main_pwr_num                      (main_pwr_num              ),
//     .pwm_clcle_data                    (pwm_clcle_data            ),//默认值1，对应轮询频率1M, 轮询频率f=1_000_000 / data
    
//     .skip_idx                          (skip_idx                  ),
//     .rotate_done                       (rotate_done               ),
//     .rotate_switch_states              (rotate_switch_states      ) 
// );


// psm_ramp psm_ramp_inst(
//     .clk_100m                          (clk_100m                  ),
//     .rst_n                             (rst_n                     ),
//     .quotient                          (quotient                  ),
//     .div_ramp_valid                    (div_ramp_valid            ),
//     .main_pwr_num                      (main_pwr_num              ),
//     .pwr_map                           ({8'd0, pwr_map[123:0]}    ),// 健康模块映射,只爬升800V
//     .ramp_data                         (ramp_data                 ),
//     .skip_idx                          (skip_idx                  ),
//     .sync_flag                         (sync_flag                 ),
	
//     .ramp_busy                         (ramp_busy                 ),
//     .ramp_switch_states                (ramp_switch_states        ) // 开关状态
// );

mode0_ctrl mode0_ctrl_inst0(
	.clk_100m                   (clk_100m            ),
    .rst_n                      (rst_n               ),
    .sync_flag                  (sync_flag           ),
	.target_voltage             (target_voltage          ),
    .module_int_800v            (module_int_800v     ),
    .module_int_400v            (module_int_400v     ),
    .pwr_map                    (pwr_map             ),// 健康模块映射
    .ramp_busy                  (ramp_busy           ),
    .ramp_switch_states         (ramp_switch_states  ),
    .mode_sel                   (mode_sel            ),//0：脉冲模式  1：直流pwm模式  2：脉冲pwm模式

    .mode0_switch_states		(mode0_switch_states)
);

pwr_out_ctrl  pwr_out_ctrl_inst (
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .sync_flag                         (sync_flag                 ),
    .rotate_done                       (rotate_done               ),
    .pwr_map                           (pwr_map                   ),
    .rotate_switch_states              (rotate_switch_states      ),
    .ramp_busy                         (ramp_busy                 ),
    .ramp_switch_states                (ramp_switch_states        ),
    .mode_sel                          (mode_sel                  ),
    .mode0_switch_states               (mode0_switch_states       ),
    .ps_pwr_switch                     (ps_pwr_switch             ),//点动模式开启模块
    .target_vol                        (target_vol                ),

    .rotate_enable                     (rotate_enable             ),
    .pwr_switch                        (pwr_switch                ) 
);


endmodule
