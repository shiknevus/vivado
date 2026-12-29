

module tb_psm_ctrl();

reg                                     clk_100m                   ;
reg                                     rst_n                      ;
reg                                     pid_en                     ;
reg                    [   7:0]         pid_kp                     ;
reg                    [   7:0]         pid_kd                     ;
reg                    [  15:0]         pid_interval               ;
reg                    [  15:0]         adc_filted_ch0             ;
reg                                     sync_flag                  ;
reg                    [  31:0]         target_voltage             ;
reg                    [ 131:0]         pwr_status                 ;
reg                    [  15:0]         main_pwr_num               ;
reg                    [  31:0]         single_freq                ;
reg                    [  31:0]         ramp_data                  ;
reg                    [   3:0]         mode_sel                   ;
reg                    [  15:0]         module_int_800v            ;
reg                    [  15:0]         module_int_400v            ;
reg                    [ 131:0]         ps_pwr_switch              ;

wire                   [ 131:0]         pwr_switch                 ;


always #5 clk_100m = ~clk_100m;

initial begin
    clk_100m          =0;
    rst_n             =0;
    pid_en            =0;
    pid_kp            =0;
    pid_kd            =0;
    pid_interval      =0;
    adc_filted_ch0    =0;
    sync_flag         =0;
    target_voltage    =0;
    pwr_status       ={132{1'b1}};
    main_pwr_num      =132;
    single_freq       =0;
    ramp_data         =1;
    mode_sel          =0;
    module_int_800v    =0;
    module_int_400v   =0;
    ps_pwr_switch    =0;
    #1000
    rst_n = 1;
    target_voltage = 80000;
    module_int_800v = 100;
    module_int_400v = 0;

    #1000
    sync_flag = 1;


end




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
    .pwr_status                        (pwr_status                ),//模块健康状态
    .main_pwr_num                      (main_pwr_num              ),
    .single_freq                       (single_freq               ),//默认值1，对应轮询频率1M, 轮询频率f=1_000_000 / data
    .ramp_data                         (ramp_data                 ),//斜坡时间设置，单位10us
    .mode_sel                          (mode_sel                  ),//0：脉冲模式  1：直流pwm模式  2：脉冲pwm模式	3：点动模式
    .module_int_800v                   (module_int_800v           ),
    .module_int_400v                   (module_int_400v           ),
    .ps_pwr_switch                     (ps_pwr_switch             ),//点动模式开启模块

    .pwr_switch                        (pwr_switch                ) 
);




endmodule
