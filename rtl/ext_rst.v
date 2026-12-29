module ext_rst(
    input                               clk_100m,
    input                               rst_n,
    input                               i_fault_rst,     // 故障复位输入，低有效。
    input                               i_total_fault,   // 总故障输入，低有效。
    input                               fault_clr_cmd,   // 内部锁定解除命令。

    output reg                          ext_fault_rst    // 外部复位输出，高有效。
);

reg [1:0]  reset_state;
reg [31:0] reset_2ms_cnt;
reg [31:0] guard_1ms_cnt;

// i_fault_rst 同步及 1 us 去抖，100 MHz 时钟下为 100 个时钟周期。
reg        i_fault_rst_d1;
reg        i_fault_rst_d2;
reg        i_fault_rst_filtered;
reg        i_fault_rst_filtered_d;
reg [31:0] fault_debounce_cnt;

localparam [31:0] FAULT_DEBOUNCE_CYCLES = 32'd100;

localparam [1:0] RESET_IDLE  = 2'd0;
localparam [1:0] RESET_PULSE = 2'd1;


wire i_fault_rst_fall = i_fault_rst_filtered_d & ~i_fault_rst_filtered;

// 对 i_fault_rst 进行同步，只有输入电平稳定保持 1 us 后才更新去抖值。
// 复位状态机使用去抖信号的下降沿作为触发条件。
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        i_fault_rst_d1      <= 1'b1;
        i_fault_rst_d2      <= 1'b1;
        i_fault_rst_filtered  <= 1'b1;
        i_fault_rst_filtered_d <= 1'b1;
        fault_debounce_cnt    <= 32'd0;
    end
    else begin
        i_fault_rst_d1       <= i_fault_rst;
        i_fault_rst_d2       <= i_fault_rst_d1;
        i_fault_rst_filtered_d <= i_fault_rst_filtered;

        if (i_fault_rst_d2 == i_fault_rst_filtered) begin
            fault_debounce_cnt <= 32'd0;
        end
        else if (fault_debounce_cnt >= (FAULT_DEBOUNCE_CYCLES - 1'b1)) begin
            i_fault_rst_filtered <= i_fault_rst_d2;
            fault_debounce_cnt   <= 32'd0;
        end
        else begin
            fault_debounce_cnt <= fault_debounce_cnt + 1'b1;
        end
    end
end

// i_fault_rst_fall 启动一个 2 ms 的外部复位脉冲。
// 只有产生新的去抖下降沿，才会再次触发复位脉冲。
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        reset_state   <= RESET_IDLE;
        reset_2ms_cnt <= 32'd0;
        guard_1ms_cnt <= 32'd0;
        ext_fault_rst <= 1'b0;
    end
    else begin
        case (reset_state)
            RESET_IDLE: begin
                ext_fault_rst <= 1'b0;
                reset_2ms_cnt <= 32'd0;
                guard_1ms_cnt <= 32'd0;

                if (i_fault_rst_fall) begin
                    reset_state <= RESET_PULSE;
                end
            end

            RESET_PULSE: begin
                // ext_fault_rst 高电平保持 2 ms：100 MHz * 2 ms。
                ext_fault_rst <= 1'b1;
                guard_1ms_cnt <= 32'd0;

                if (reset_2ms_cnt >= 32'd199_999) begin
                    ext_fault_rst <= 1'b0;
                    reset_state   <= RESET_IDLE;
                    reset_2ms_cnt <= 32'd0;
                end
                else begin
                    reset_2ms_cnt <= reset_2ms_cnt + 1'b1;
                end
            end

            default: begin
                reset_state   <= RESET_IDLE;
                reset_2ms_cnt <= 32'd0;
                guard_1ms_cnt <= 32'd0;
                ext_fault_rst <= 1'b0;
            end
        endcase
    end
end

endmodule
