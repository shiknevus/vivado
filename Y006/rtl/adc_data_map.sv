/*
 * @FilePath: \undefinedd:\workspace\project\zb_26_y006\zb_26_y006\zb_26_y006.srcs\sources_1\new\adc_data_map.sv
 * @Author: Lu Haiyang
 * @Date: 2026-06-24 00:13:54
 * @LastEditTime: 2026-08-04 17:18:51
 * @Description: 
 */
module adc_data_map (
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input                               ramp_busy                  ,
    input                               sync_flag                  ,
    input                               m0_close_loop_en           ,
    input              [  15:0]         ps_module_int_800v         ,
    input              [  15:0]         ps_module_int_400v         ,
    input              [  15:0]         adc_data                   ,
    input              [  31:0]         target_voltage             ,
    input              [  31:0]         sample_cycle1               ,//调节周期
	input              [  31:0]         sample_cycle2              ,//调节周期
	input              [  31:0]         sample_cycle3              ,//调节周期
    input              [  15:0]         limit_delta                ,//动态限幅
    input              [  15:0]         step_size                  ,//每次增量步长
    input              [  31:0]         dead_zone1                  ,//死区大小
	input              [  31:0]         dead_zone2                  ,//死区大小
	input              [  31:0]         dead_zone3                  ,//死区大小
	input              [  31:0]         zero_offset                  ,//零点失调时间

    output             [  15:0]         module_int_800v            ,
    output             [  15:0]         module_int_400v             

);

reg		[31:0]		dead_zone;
reg	[31:0]		sample_cycle;
reg		[31:0]		cnt_30ms;
reg		[15:0]		pl_module_int_800v;
reg		[15:0]		pl_module_int_400v;
reg		[15:0]		pl_module_int_800v_r;
reg		[15:0]		pl_module_int_400v_r;
wire [31:0] ctrl_vol;
wire [15:0]  step_cnt;          // ctrl_vol / 400
wire [15:0]  step_cnt_raw;
wire ctrl_vol_valid;
reg	[31:0]	adc_voltage_r;
reg	[31:0]	cnt_sample;
reg			sample_flag;
reg			zero_offset_flag;

// 修改初始值需要同步修改psm_ramp中的初始值
// assign module_int_800v = m0_close_loop_en ? pl_module_int_800v : (ps_module_int_800v - ps_module_int_800v[15:3]);
assign module_int_800v = m0_close_loop_en ? pl_module_int_800v : ps_module_int_800v;
assign module_int_400v = m0_close_loop_en ? pl_module_int_400v : ps_module_int_400v;

// 采样计数逻辑
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		cnt_30ms <= 0;
		sample_cycle <= sample_cycle1;
		dead_zone <= dead_zone1;
	end
	else if (sync_flag && !ramp_busy) begin
		if (cnt_30ms >= 3_000_000) begin
			sample_cycle <= sample_cycle3;
			dead_zone <= dead_zone3;
			cnt_30ms <= cnt_30ms;
		end
		else if (cnt_30ms >= 500_000) begin
			sample_cycle <= sample_cycle2;
			dead_zone <= dead_zone2;
			cnt_30ms <= cnt_30ms + 1;
		end
		else begin
			cnt_30ms <= cnt_30ms + 1;
		end
	end
	else begin
		cnt_30ms <= 0;
		sample_cycle <= sample_cycle1;
		dead_zone <= dead_zone1;
	end
end
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		sample_flag <= 0;
		cnt_sample <= 0;
		zero_offset_flag <= 0;
	end
	else if (sync_flag && !ramp_busy) begin
		if (!zero_offset_flag && cnt_sample >= zero_offset) begin
			zero_offset_flag <= 1;
			cnt_sample <= 0;
		end
		else if (zero_offset_flag && cnt_sample >= sample_cycle) begin
			sample_flag <= 1;
			cnt_sample <= 0;
		end
		else begin
			sample_flag <= 0;
			cnt_sample <= cnt_sample + 1;
		end
	end
	else begin
		zero_offset_flag <= 0;
		sample_flag <= 0;
		cnt_sample <= 0;
	end
end

//------------------------- ADC数据处理 -------------------------
// ===== 新增：21.4 系数分解（放在 always 块外面） =====
wire [23:0] term1 = {adc_data, 4'd0};   // ×16
wire [23:0] term2 = {adc_data, 2'd0};   // ×4
wire [23:0] term3 = adc_data;           // ×1
wire [23:0] term4 = adc_data >> 2;      // ×0.25
wire [23:0] term5 = adc_data >> 3;      // ×0.125
wire [23:0] term6 = adc_data >> 6;      // ×0.015625
wire [23:0] term7 = adc_data >> 7;      // ×0.0078125 (减项)

wire [23:0] sum_pos = term1 + term2 + term3 + term4 + term5 + term6;
wire [23:0] sum_neg = term7;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        adc_voltage_r <= 0;
    end
    else begin
        adc_voltage_r <= (sum_pos - sum_neg) + 409;  // 原：×22，现：×21.3828125 + 409
    end
end


linear_ctrl linear_ctrl_inst(
    .clk_100m                          (clk_100m                  ),// 100MHz时钟
    .rst_n                             (rst_n                     ),// 复位（低有效）
	.sync_flag(sync_flag),
	.ramp_busy(ramp_busy),
    .enable                            (m0_close_loop_en          ),// 使能信号（高电平有效）
    .target_vol                        (target_voltage            ),
    .feedback_vol                      (adc_voltage_r             ),// 反馈电压（来自ADC）
    .feedback_valid                    (sample_flag               ),// 反馈数据有效指示
    .limit_delta                       (limit_delta               ),
    .step_size                         (step_size                 ),
    .dead_zone                         (dead_zone                 ),
    
    .ctrl_vol                          (ctrl_vol                  ),// 控制输出电压
    .ctrl_valid                        (ctrl_vol_valid            ) // 控制输出有效指示
);

assign step_cnt = ctrl_vol / 400;  
assign step_cnt_raw = target_voltage / 400;
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pl_module_int_800v_r <= 0;
        pl_module_int_400v_r <= 0;
    end
    else begin
        pl_module_int_800v_r <= {1'b0, step_cnt[15:1]};
        pl_module_int_400v_r <= {15'd0, step_cnt[0]};
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pl_module_int_800v <= 0;
        pl_module_int_400v <= 0;
    end
	else if (pl_module_int_800v_r >= 115) begin
		pl_module_int_800v <= 115;
        pl_module_int_400v <= 1;
	end
	else if (pl_module_int_800v_r > step_cnt_raw[15:1] + 15) begin
		pl_module_int_800v <= step_cnt_raw[15:1] + 15;
        pl_module_int_400v <= 1;
	end
    else begin
        pl_module_int_800v <= pl_module_int_800v_r;
        pl_module_int_400v <= pl_module_int_400v_r;
    end
end







endmodule