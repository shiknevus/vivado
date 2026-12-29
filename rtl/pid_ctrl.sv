module pid_ctrl (
    input                         clk_100m                   ,
    input                         rst_n                      ,
    input        [   7:0]         pid_kp                     ,//不能设0，初次调试建议从小的值开始
    input        [   7:0]         pid_kd                     ,//不能设0，初次调试建议从小的值开始
    input                         pid_en                     ,
    input        [  31:0]         target                     ,//不能超过84*800=67200
    input        [  31:0]         feedback                   ,//不能超过84*800=67200
    input                         feedback_valid             ,
    
	output	reg					  pid_data_valid			,
    output reg   [  31:0]         pid_data                    
);


// 内部寄存器（使用有符号数）
reg signed [31:0] error_curr;      // 当前误差 e(k)
reg signed [31:0] error_prev;      // 上一次误差 e(k-1)
wire signed [39:0] diff_term;       // 微分项
wire signed [39:0] prop_term;       // 比例项
reg signed [41:0] pd_output;       // PD输出
reg    signed     [41:0]           pid_data_reg;
reg				pid_data_reg_valid;
reg	[3:0]	cnt_wait;

// 中间变量
reg [2:0] state;
reg signed [31:0] error_diff;      // 误差差值 e(k) - e(k-1)

// 状态定义
localparam [2:0] IDLE       = 3'b000;
localparam [2:0] CALC_ERROR = 3'b001;
localparam [2:0] WAIT       = 3'b010;
localparam [2:0] UPDATE_OUT = 3'b011;

// 一段式状态机
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state <= IDLE;
        error_curr <= 0;
        error_prev <= 0;
        pd_output <= 0;
		pid_data_reg <= target;
		pid_data_reg_valid <= 0;
		cnt_wait <= 0;
    end else begin
		pid_data_reg_valid <= 0;
        case (state)
            IDLE: begin
                if (pid_en && feedback_valid) begin
                    // 保存上一次误差
                    error_prev <= error_curr;
                    
                    // 计算当前误差（有符号）：e(k) = target - feedback
                    error_curr <= $signed(target) - $signed(feedback);

                    state <= CALC_ERROR;
                end
            end
            
            CALC_ERROR: begin
                // 计算误差差值：e(k) - e(k-1)
                error_diff <= error_curr - error_prev;
                
                state <= WAIT;
            end

			WAIT: begin
				if (cnt_wait >= 3) begin
					// PD输出：u(k) = 比例项 + 微分项
					pd_output <= pd_output + prop_term + diff_term;
					state <= UPDATE_OUT;
					cnt_wait <= 0;
				end
				else begin
					cnt_wait <= cnt_wait + 1;
				end
			end
            
            UPDATE_OUT: begin
                pid_data_reg <= pid_data_reg + (pd_output >>> 8);
				pid_data_reg_valid <= 1;
                state <= IDLE;
            end
            
            default: state <= IDLE;
        endcase
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
		pid_data <= 0;
	end
	else if (pid_data_reg <= 0) begin
		pid_data <= 0;
	end
	else if (pid_data_reg > 0 ) begin
		if (pid_data_reg >= target + 1000) begin
			pid_data <= target + 1000;
		end
		else if (pid_data_reg <= target - 1000) begin
			if (target >= 1000) begin
				pid_data <= target - 1000;
			end
			else begin
				pid_data <= 0;
			end
		end
	end
	else begin
		pid_data <= pid_data_reg;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
		pid_data_valid <= 0;
	end
	else begin
		pid_data_valid <= pid_data_reg_valid;
	end
end


// 比例项：Kp * e(k)
a32sig_b8un a32sig_b8un_inst0 (
  .CLK(clk_100m),  // input wire CLK
  .A(error_curr),      // input wire [31 : 0] A
  .B(pid_kp),      // input wire [7 : 0] B
  .P(prop_term)      // output wire [39 : 0] P
);

// 微分项：Kd * [e(k) - e(k-1)]
a32sig_b8un a32sig_b8un_inst1 (
  .CLK(clk_100m),  // input wire CLK
  .A(error_diff),      // input wire [31 : 0] A
  .B(pid_kd),      // input wire [7 : 0] B
  .P(diff_term)      // output wire [39 : 0] P
);


endmodule