`timescale 1ns / 1ps
//仿真通过  luhaiyang  2026.4.22
module sync_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [   3:0]         mode_sel                   ,//0：内触发多脉冲模式  1：内触发直流pwm模式  2：内触发多脉冲pwm模式	3：点动模式	4：外触发脉冲模式
	input								ps_ext_mode_en			   ,//上位机外触发模式的使能
    input                               pl_psm_en                  ,//软件开使能
    input                               ps_psm_en                  ,//硬件使能
    input              [  63:0]         trig_interval              ,//触发间隔
    input              [  31:0]         trig_num                   ,//触发次数
    input              [  31:0]         trig_width                 ,//触发脉宽
    input                               i_seq_cmd                  ,//时序指令
    
    (* mark_debug = "true" *)output                              n_trig_done                ,
    (* mark_debug = "true" *)output             [  31:0]         trig_cnt                   ,
    (* mark_debug = "true" *)output reg                          sync_flag                   
);

(* mark_debug = "true" *)reg	[3:0]	mode_sel_d;
(* mark_debug = "true" *)reg	[63:0]	pluse_width;
(* mark_debug = "true" *)reg	[63:0]	inter_trig_cycle;
(* mark_debug = "true" *)reg	[31:0]	n_inter_trig_num;
(* mark_debug = "true" *)reg			psm_en;
(* mark_debug = "true" *)wire   		sync_flag_r0, sync_flag_r1;


always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		mode_sel_d <= 1;
		pluse_width <= {32'd0, trig_width};
		inter_trig_cycle <= 0;
		n_inter_trig_num <= 0;
	end
	else if (mode_sel == 0 || mode_sel == 5) begin	//内触发多脉冲模式
		mode_sel_d <= 1;
		pluse_width <= {32'd0, trig_width};
		inter_trig_cycle <= trig_interval;
		n_inter_trig_num <= trig_num;
	end
	else if (mode_sel == 3) begin	//点动模式
		mode_sel_d <= 1;
		pluse_width <= {64{1'b1}};
		inter_trig_cycle <= {64{1'b1}};
		n_inter_trig_num <= {32{1'b1}};	
	end
	else if (mode_sel == 4) begin	//外触发模式
		mode_sel_d <= 2;
		pluse_width <= {64{1'b1}};
		inter_trig_cycle <= {64{1'b1}};
		n_inter_trig_num <= {32{1'b1}};	
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		psm_en <= 0;
	end
	else if (mode_sel == 4) begin
		psm_en <= pl_psm_en  && ps_ext_mode_en;
	end
	else begin
		psm_en <= pl_psm_en && ps_psm_en;
	end
end


sync_mode_0 sync_mode_inst (
  .clk_100m(clk_100m),                  // input wire clk_100m
  .rst_n(rst_n),                        // input wire rst_n
  .mode_sel(mode_sel_d),                  // input wire [3 : 0] mode_sel
  .trig_en(psm_en),                    // input wire trig_en
  .inter_trig_cycle(inter_trig_cycle),  // input wire [63 : 0] inter_trig_cycle
  .n_inter_trig_num(n_inter_trig_num),  // input wire [31 : 0] n_inter_trig_num
  .ext_trig(1'b0),                  // input wire ext_trig
  .n_trig_done(n_trig_done),            // output wire n_trig_done
  .trig_cnt(trig_cnt),                  // output wire [31 : 0] trig_cnt
  .sync_flag(sync_flag_r0)                // output wire sync_flag
);


pwm_ctrl_1 pwm_ctrl_inst (
    .clk_100m                          (clk_100m                  ),// input wire clk_100m
    .rst_n                             (rst_n                     ),// input wire rst_n
    .pwm_en                            (psm_en                    ),// input wire pwm_en
    .sync_flag                         (sync_flag_r0                 ),// input wire sync_flag
    .pulse_delay                       (0               ),// input wire [63 : 0] pulse_delay
    .pluse_width                       (pluse_width               ),// input wire [63 : 0] pluse_width
    .pwm_out                           (sync_flag_r1                   ) // output wire pwm_out
);

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		sync_flag <= 0;
	end
	else if (psm_en) begin
		if (mode_sel == 4) begin
			sync_flag <= ~i_seq_cmd_d;
		end
		else begin
			sync_flag <= sync_flag_r1;
		end
	end
	else begin
		sync_flag <= 0;
	end
end

//------------------------------ i_seq_cmd 去抖 ------------------------------
reg [3:0] seq_cmd_cnt;      // 0~10，4bit
reg       i_seq_cmd_r;      // 同步寄存器
reg       i_seq_cmd_d;      // 去抖后的 seq_cmd

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        i_seq_cmd_r <= 1'b0;
        i_seq_cmd_d <= 1'b0;
        seq_cmd_cnt <= 4'd0;
    end
    else begin
        i_seq_cmd_r <= i_seq_cmd;                  // 先同步一拍
        
        if (i_seq_cmd_r == i_seq_cmd_d) begin
            seq_cmd_cnt <= 4'd0;                   // 稳定，清零
        end
        else begin
            if (seq_cmd_cnt >= 4'd9) begin         // 连续 10 个周期不一致
                i_seq_cmd_d <= i_seq_cmd_r;        // 更新去抖输出
                seq_cmd_cnt <= 4'd0;
            end
            else begin
                seq_cmd_cnt <= seq_cmd_cnt + 1'b1; // 继续计数
            end
        end
    end
end




endmodule