module sync_mode(
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [   3:0]         mode_sel                   ,//0：inter_trig  1：n_inter_trig 2：external_trig
    input                               trig_en                    ,
    input              [  63:0]         inter_trig_cycle           ,
    input              [  31:0]         n_inter_trig_num           ,
    input                               ext_trig                   ,
    
    output reg                          n_trig_done                ,
    output reg         [  31:0]         trig_cnt                   ,
    output reg                          sync_flag                   
);

// 内部变量定义
reg [63:0] cycle_cnt;           // 周期计数器
reg ext_trig_dly;               // 外部触发信号延迟一拍
reg ext_trig_rise;              // 外部触发信号上升沿
reg [63:0] interval_cnt;        // 间隔计数器（用于模式2）

// 外部触发信号上升沿检测
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        ext_trig_dly <= 0;
        ext_trig_rise <= 0;
    end
    else begin
        ext_trig_dly <= ext_trig;
        ext_trig_rise <= ext_trig & ~ext_trig_dly;
    end
end

// 主控制逻辑
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        sync_flag <= 0;
        cycle_cnt <= 64'd0;
        trig_cnt <= 32'd0;
        interval_cnt <= 64'd0;
    end
    else if (trig_en) begin
        case (mode_sel)
            // 模式0：inter_trig - 内触发模式
            4'd0 : begin
                if (inter_trig_cycle == 64'd0) begin
                    sync_flag <= 1;
					trig_cnt <= trig_cnt + 32'd1;
                    cycle_cnt <= 64'd0;
                end
                else if (cycle_cnt >= inter_trig_cycle - 1) begin
                    sync_flag <= 1;
					trig_cnt <= trig_cnt + 32'd1;
                    cycle_cnt <= 64'd0;
                end
                else begin
                    sync_flag <= 0;
                    cycle_cnt <= cycle_cnt + 64'd1;
                end
            end

            // 模式1：n_inter_trig - 多触发模式
            4'd1 : begin
                if (n_inter_trig_num == 32'd0) begin
                    // 触发次数为0，不触发
                    sync_flag <= 0;
                    interval_cnt <= 64'd0;
                end
                else if (trig_cnt >= n_inter_trig_num) begin
                    // 已完成触发次数，停止输出
                    sync_flag <= 0;
                    interval_cnt <= 64'd0;
                end
                else begin
                    if (inter_trig_cycle == 64'd0) begin
                        // 间隔为0：每个时钟周期输出高电平
                        sync_flag <= 1;
                        trig_cnt <= trig_cnt + 32'd1;
                        interval_cnt <= 64'd0;
                    end
                    else begin
                        // 间隔不为0：按间隔输出脉冲
                        if (interval_cnt == 64'd0) begin
                            sync_flag <= 1;
                            trig_cnt <= trig_cnt + 32'd1;
                            interval_cnt <= interval_cnt + 64'd1;
                        end
                        else if (interval_cnt >= inter_trig_cycle) begin
                            sync_flag <= 0;
                            interval_cnt <= 64'd0;
                        end
                        else begin
                            sync_flag <= 0;
                            interval_cnt <= interval_cnt + 64'd1;
                        end
                    end
                end
            end

            // 模式2：external_trig - 外部触发模式
            4'd2 : begin
                if (ext_trig_rise) begin
                    sync_flag <= 1;
					trig_cnt <= trig_cnt + 32'd1;
                end
                else begin
                    sync_flag <= 0;
                end
                cycle_cnt <= 64'd0;
                interval_cnt <= 64'd0;
            end

            default : begin
                sync_flag <= 0;
                cycle_cnt <= 64'd0;
                trig_cnt <= 32'd0;
                interval_cnt <= 64'd0;
            end
        endcase
    end
    else begin
        sync_flag <= 0;
        cycle_cnt <= 64'd0;
        trig_cnt <= 32'd0;
        interval_cnt <= 64'd0;
    end
end




//------------------------ 结束标志 ----------------------------
reg         state;
reg [95:0]  counter;
wire	[95:0]	total_time;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state <= 0;
        counter <= 96'd0;
        n_trig_done <= 1'b0;
    end
    else if (trig_en && mode_sel == 1) begin
        case (state)
            0: begin
                if (counter >= (total_time + 100_000_000)) begin
                    state <= 1;
                    counter <= 96'd0;
                end
                else begin
                    counter <= counter + 96'd1;
                end
                n_trig_done <= 1'b0;
            end
            
            1: begin
				if (counter >= 100_000_000) begin
					state <= 0;
                    counter <= 96'd0;
                    n_trig_done <= 1'b0;
				end
				else begin
					counter <= counter + 96'd1;
                    n_trig_done <= 1'b1;
				end
            end
        endcase
    end
    else begin
        state <= 0;
        counter <= 96'd0;
        n_trig_done <= 1'b0;
    end
end



mult_trig mult_trig_inst (
  .CLK(clk_100m),  // input wire CLK
  .A(inter_trig_cycle),      // input wire [63 : 0] A
  .B(n_inter_trig_num),      // input wire [31 : 0] B
  .P(total_time)      // output wire [95 : 0] P
);

endmodule