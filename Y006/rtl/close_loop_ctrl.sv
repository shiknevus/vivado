module close_loop_ctrl (
	input			clk_100m		,
	input			rst_n			,
	input	[15:0]	adc_vol_data	,	//adc电压通道实际电压值，单位mv
	input	[31:0]	target_vol		,
	input			rotate_enable	,
	
	output			pid_data_valid	,
	output	[31:0]	pid_data		
);




linear_ctrl linear_ctrl_inst(
    .clk_100m          (clk_100m          )         ,// 100MHz时钟
    .rst_n             (rst_n             )         ,// 复位（低有效）
    .enable            (rotate_enable       )         ,// 使能信号（高电平有效）
    .target_vol        (target_vol        )         ,
    .feedback_vol      (feedback_vol      )         ,// 反馈电压（来自ADC）
    .feedback_valid    (feedback_valid    )         ,// 反馈数据有效指示
    
    .ctrl_vol          (pid_data)         ,// 控制输出电压
    .ctrl_valid        (pid_data_valid)          // 控制输出有效指示
);


endmodule