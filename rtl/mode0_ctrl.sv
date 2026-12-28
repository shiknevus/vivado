`timescale 1ns / 1ps
//模式0：脉冲模式 
//脉冲模式输出控制
module mode0_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input                               sync_flag                  ,
    input              [  31:0]         target_voltage             ,
    input              [  15:0]         module_int_800v            ,
    input              [  15:0]         module_int_400v            ,
    input              [ 131:0]         pwr_map                    ,// 健康模块映射
    input                               ramp_busy                  ,
    input              [ 131:0]         ramp_switch_states         ,
    input              [   3:0]         mode_sel                   ,//0：脉冲模式  1：直流pwm模式  2：脉冲pwm模式

    output reg         [ 131:0]         mode0_switch_states         
);

// 状态定义
parameter IDLE      			= 3'b000,
          RESET_STATE      		= 3'b001,  // 复位状态
          CONFIG_800V      		= 3'b010,  // 配置800V模块
          CONFIG_400V      		= 3'b011,  // 配置400V模块
          DONE_STATE       		= 3'b100;  // 完成状态

reg   					[7:0]			open_count;
reg                                     valid_flag                 ;
reg                                     sync_flag_r                ;
reg                                     ramp_busy_r                ;
reg                    [  123:0]         v800_switch_states         ;
reg                    [   7:0]         v400_switch_states         ;
reg                    [  131:0]         mode0_switch_states_r      ;
reg                    [  131:0]         pwr_map_r                  ;
reg                    [  131:0]         pwr_map_old                ;// 保存旧的健康状态
reg                    [  15:0]         module_int_800v_r          ;// 保存旧的800V模块数量
reg                    [  15:0]         module_int_400v_r          ;// 保存旧的400V模块数量
reg                    [  15:0]         cnt_800v                   ;// 已开启的800V模块数量
reg                    [  15:0]         cnt_400v                   ;// 已开启的400V模块数量
reg                    [   2:0]         state                      ;
reg                    [   7:0]         search_index               ;// 搜索索引
reg                                     config_pending             ;// 配置待处理标志（需要重新配置）

// 下降沿检测
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
		pwr_map_r <= 0;
		pwr_map_old <= 0;
		module_int_800v_r <= 0;
		module_int_400v_r <= 0;
		ramp_busy_r <= 0;
		sync_flag_r <= 0;
    end
    else begin
		pwr_map_r <= pwr_map;
		pwr_map_old <= pwr_map_r;
		module_int_800v_r <= module_int_800v;
		module_int_400v_r <= module_int_400v;
		ramp_busy_r <= ramp_busy;
		sync_flag_r <= sync_flag;
    end
end

// // valid_flag生成
// always @(posedge clk_100m or negedge rst_n) begin
// 	if (!rst_n) begin
// 		valid_flag <= 0;
// 	end
// 	else if (!sync_flag && sync_flag_r) begin
// 		valid_flag <= 0;
// 	end
// 	else if ((ramp_busy && !ramp_busy_r) || (module_int_400v && target_voltage < 800 && sync_flag)) begin
// 		valid_flag <= 1;
// 	end
// end

// 输出选择
// always @(posedge clk_100m or negedge rst_n) begin
// 	if (!rst_n) begin
// 		mode0_switch_states <= 0;
// 	end
// 	else if (valid_flag) begin
// 		if (ramp_busy) begin
// 			mode0_switch_states <= ramp_switch_states;
// 		end
// 		else begin
// 			mode0_switch_states <= mode0_switch_states_r;
// 		end
// 	end
// 	else begin
// 		mode0_switch_states <= 0;
// 	end
// end
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		mode0_switch_states <= 0;
	end
	else if (sync_flag) begin
		mode0_switch_states <= mode0_switch_states_r;
	end
	else begin
		mode0_switch_states <= 0;
	end
end

integer i;
// 主控制逻辑 - 800V和400V错误标志分开
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
		v800_switch_states <= 0;
		v400_switch_states <= 0;
		mode0_switch_states_r <= 0;
        cnt_800v <= 0;
        cnt_400v <= 0;
        state <= IDLE;
        search_index <= 0;
        config_pending <= 1'b1;
		open_count <= 0;
    end
	else if (sync_flag && (mode_sel == 0 || mode_sel == 4)) begin
		// 检测健康状态变化或模块数量变化
		if (pwr_map_r != pwr_map_old || 
		    module_int_800v != module_int_800v_r || 
		    module_int_400v != module_int_400v_r) begin
			config_pending <= 1'b1;
		end
		
		case (state)
			IDLE: begin
				if (config_pending) begin
					state <= RESET_STATE;
					config_pending <= 1'b0;
				end
			end
			
			RESET_STATE: begin
				// 完全复位所有状态
				v800_switch_states <= 0;
				v400_switch_states <= 0;
				cnt_800v <= 0;
				cnt_400v <= 0;
				search_index <= 0;
				// 开始配置800V模块
				state <= CONFIG_800V;
			end
			
			CONFIG_800V: begin
				// 配置800V模块：从索引0开始，逐个开启健康模块
				// 搜索到最后一个就不再搜索，能开几个就开几个
				if (cnt_800v < module_int_800v && search_index <= 123) begin
					// 检查当前索引的模块是否健康
					if (pwr_map_r[search_index] == 1'b1) begin
						// 找到健康的模块，开启它
						v800_switch_states[search_index] <= 1'b1;
						cnt_800v <= cnt_800v + 1;
					end
					// 继续查找下一个
					search_index <= search_index + 1;
				end
				else begin
					search_index <= 0;
					state <= CONFIG_400V;
				end
			end
			
			CONFIG_400V: begin
				if (module_int_400v) begin
					if (pwr_map_r[124]) begin
						v400_switch_states <= 8'b0000_0001;
					end
					else if (pwr_map_r[125]) begin
						v400_switch_states <= 8'b0000_0010;
					end
					else if (pwr_map_r[126]) begin
						v400_switch_states <= 8'b0000_0100;
					end
					else if (pwr_map_r[127]) begin
						v400_switch_states <= 8'b0000_1000;
					end
					else if (pwr_map_r[128]) begin
						v400_switch_states <= 8'b0001_0000;
					end
					else if (pwr_map_r[129]) begin
						v400_switch_states <= 8'b0010_0000;
					end
					else if (pwr_map_r[130]) begin
						v400_switch_states <= 8'b0100_0000;
					end
					else if (pwr_map_r[131]) begin
						v400_switch_states <= 8'b1000_0000;
					end
				end
				else begin
					v400_switch_states <= 8'b0000_0000;
				end
				state <= DONE_STATE;
				//     // 只在module_int_400v有效时处理
				// if (module_int_400v > 0 && module_int_400v <= 8) begin
				//     for (i = 0; i < 8; i = i + 1) begin
				//         if (pwr_map_r[124 + i] && (open_count < module_int_400v)) begin
				//             v400_switch_states[i] <= 1'b1;
				//             open_count <= open_count + 1;
				//         end
				//     end
				//     // 循环结束或达到目标数量，跳转
				//     state <= DONE_STATE;
				// end
				// else begin
				// 	state <= DONE_STATE;
				// end
			end
			
			DONE_STATE: begin
				// 配置完成，输出已在mode0_switch_states_r中
				state <= IDLE;
				mode0_switch_states_r <= {v400_switch_states, v800_switch_states};
			end
			
			default: state <= IDLE;
		endcase
		
		// 在配置过程中，如果检测到新的变化，立即重新配置
		if (config_pending && state != IDLE && state != RESET_STATE) begin
			state <= RESET_STATE;
			config_pending <= 1'b0;
		end
	end
    else begin
        // 非使能状态
		mode0_switch_states_r <= 0;
        cnt_800v <= 0;
        cnt_400v <= 0;
        state <= IDLE;
        search_index <= 0;
        config_pending <= 1'b1;
    end
end

endmodule