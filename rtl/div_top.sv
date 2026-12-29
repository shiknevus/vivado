//仿真通过	2025.11.24	luhaiyang

`timescale 1ns / 1ps

module div_top (
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [  31:0]         target_vol             ,
    input              [  31:0]         pid_data                   ,
    input                               pid_data_valid             ,

    output reg         [  31:0]         quotient                   ,
    output reg         [  15:0]         remainder                  ,
    output reg                          div_pid_valid             ,
    output reg                          div_ramp_valid            
    );

//-----------------------输入同步------------------------
reg	[31:0]		target_vol_d;	
reg				change_valid;	
reg	[31:0]		pid_data_d;
reg             pid_valid_d;

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		target_vol_d <= 0;
		pid_data_d <= 0;
        pid_valid_d <= 0;
	end
	else begin
		target_vol_d <= target_vol;
		pid_data_d <= pid_data;
        pid_valid_d <= pid_data_valid;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		change_valid <= 0;
	end
	else if (target_vol != target_vol_d) begin
		change_valid <= 1;
	end
	else begin
		change_valid <= 0;
	end
end

//----------------------- main code ------------------------
reg		[31:0]	dividend;
reg				div_start;
reg				div_valid;
wire 	[47:0]	div_out;
wire			div_done;
reg				div_rst;
reg		[3:0]	rst_cnt;

reg				calc_mode;  // 0: PID模式, 1: ramp模式
reg		[1:0]	state;
parameter	IDLE  = 2'd0,
			CALC  = 2'd1,  // 合并计算状态
			RESET = 2'd2;	

// valid信号保持
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		div_valid <= 0;
	end
	else begin
		if (div_start) begin
			div_valid <= 1;
		end
		else if (div_done) begin
			div_valid <= 0;
		end
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		quotient <= 0;
		remainder <= 0;
		dividend <= 0;
		div_start <= 0;
		state <= IDLE;
		calc_mode <= 0;
		div_ramp_valid <= 0;
		div_pid_valid <= 0;
		div_rst <= 0;
		rst_cnt <= 0;
	end
	else begin
		// 默认值
		div_ramp_valid <= 0;
		div_pid_valid <= 0;
		div_rst <= 1;
		div_start <= 0;
		
		case (state)
			IDLE : begin
				if (change_valid) begin
					state <= RESET;
					dividend <= target_vol_d;
					calc_mode <= 1;  // ramp模式
					rst_cnt <= 0;
					div_rst <= 0;
				end
				else if (pid_valid_d) begin
					state <= RESET;
					dividend <= pid_data_d;
					calc_mode <= 0;  // PID模式
					rst_cnt <= 0;
					div_rst <= 0;
				end
			end

			CALC : begin
				// 在计算状态下如果收到手动改变信号，立即进入复位状态
				if (change_valid) begin
					state <= RESET;
					dividend <= target_vol_d;
					calc_mode <= 1;  // ramp模式
					rst_cnt <= 0;
					div_rst <= 0;
				end
				// 计算完成
				else if (div_done) begin
					quotient <= (div_out[47:16] < 124) ? div_out[47:16] : 124;
					remainder <= div_out[15:0];
					div_ramp_valid <= calc_mode;
					div_pid_valid <= ~calc_mode;
					
					state <= IDLE;
				end
			end

			RESET : begin
				if (rst_cnt < 15) begin
					rst_cnt <= rst_cnt + 1;
					div_rst <= 0;
				end
				else begin
					rst_cnt <= 0;
					div_rst <= 1;
					div_start <= 1;
					state <= CALC;  // 复位完成后直接进入计算状态
				end
			end
			
			default: state <= IDLE;
		endcase
	end
end

div_gen_0 div_gen_0_inst (
  .aclk(clk_100m),
  .aresetn(div_rst),
  .s_axis_divisor_tvalid(1'b1),
  .s_axis_divisor_tdata(800),	//分母
  .s_axis_dividend_tvalid(div_valid),
  .s_axis_dividend_tdata(dividend),	//分子
  .m_axis_dout_tvalid(div_done),
  .m_axis_dout_tdata(div_out)
);

endmodule