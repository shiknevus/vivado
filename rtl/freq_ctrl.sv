`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/02/25 13:46:12
// Design Name: 
// Module Name: freq_ctrl
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
/*
单个模块频率可设：f单 <= 1000
总健康模块数量：n总
总输出pwm频率：f总 = f单 * n总
目标电压值：V
同时工作的模块数量：n运行 = V / 800

轮询周期：单个模块从开到关的时间
单个模块脉宽（开启时间单位ns）：T = 轮询周期 * n运行 = （1000,000,000 / f总） * n运行

单个模块占空比：单个模块脉宽 / 单个模块周期 = T / （1,000,000,000 / f单）
= n运行 * f单 / f总

data = 1,000,000 / 轮询频率 = 1,000,000 / f总
        = 1,000,000 / (f单 * n总) 


单个模块频率*使用模块数量=总频率
1,000,000是FPGA设计时将输出的总pwm周期按照100m时钟（10ns）的100份作为输出pwm调节的总基数，从而实现1%的输出电压调节精度。1s=1,000,000,000ns=1,000,000 * 100 * 10ns
例：轮询频率是1，对应data是1,000,000，即每100个时钟周期轮询一次，在这100个时钟周期内进行输出的pwm无极调压。
*/


module freq_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [  31:0]         single_freq                ,
    input              [  131:0]         pwr_map                    ,

    output reg         [  31:0]         pwm_clcle_data              
);


reg                    [ 131:0]         pwr_map_r                  ;
reg                    [  15:0]         used_pwr_num_r             ;
reg                    [  15:0]         used_pwr_num               ;
reg                    [   3:0]         state                      ;
reg                    [  15:0]         cnt                        ;

reg                    [  31:0]         total_freq                 ;
wire                   [  47:0]         total_freq_r               ;

wire                                    calc_valid                 ;
wire                   [  39:0]         pwm_clcle_data_r           ;

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		pwr_map_r <= 0;
		used_pwr_num_r <= 0;
		used_pwr_num <= 0;
		state <= 0;
		cnt <= 0;
	end
	else begin
		case (state)
			0 : begin
				pwr_map_r <= pwr_map;
				used_pwr_num_r <= 0;
				cnt <= 0;
				state <= 1;
			end

			1: begin
				if (cnt >= 99) begin
					used_pwr_num <= used_pwr_num_r;
					state <= 0;
				end
				else begin
					cnt <= cnt + 1;
					used_pwr_num_r <= used_pwr_num_r + pwr_map_r[0];
					pwr_map_r <= pwr_map_r >> 1;
				end
			end
			default: ;
		endcase
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		total_freq <= 1;
	end
	else if (!total_freq_r) begin
		total_freq <= 1;
	end
	else begin
		total_freq <= total_freq_r[31:0];
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		pwm_clcle_data <= 1_000_000;
	end
	else if (calc_valid && total_freq_r) begin
		if (pwm_clcle_data_r[7:0]) begin	//小数存在
			pwm_clcle_data = pwm_clcle_data_r[39:8] + 1;
		end
		else begin
			pwm_clcle_data = pwm_clcle_data_r[39:8];
		end
	end
end


a32_b16_multiplier total_freq_inst (
  .CLK(clk_100m),    // input wire CLK
  .A(single_freq),        // input wire [31 : 0] A
  .B(used_pwr_num),        // input wire [15 : 0] B
  .SCLR(~rst_n),  // input wire SCLR
  .P(total_freq_r)        // output wire [47 : 0] P
);

div_gen_1 pwm_cycle_data_inst (
  .aclk(clk_100m),                                      // input wire aclk
  .s_axis_divisor_tvalid(1),    // input wire s_axis_divisor_tvalid
  .s_axis_divisor_tdata({total_freq}),      // input wire [31 : 0] s_axis_divisor_tdata
  .s_axis_dividend_tvalid(1),  // input wire s_axis_dividend_tvalid
  .s_axis_dividend_tdata(32'd10_000_000),    // input wire [31 : 0] s_axis_dividend_tdata
  .m_axis_dout_tvalid(calc_valid),          // output wire m_axis_dout_tvalid
  .m_axis_dout_tdata(pwm_clcle_data_r)            // output wire [39 : 0] m_axis_dout_tdata
);
endmodule
