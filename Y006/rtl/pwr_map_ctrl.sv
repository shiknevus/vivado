module pwr_map_ctrl (
    input               clk_100m,
    input               rst_n,
    input      [131:0]   pwr_status,
    input      [15:0]   main_pwr_num,

    output reg         map_ready,    // 映射完成信号
    output reg [131:0]  pwr_map
);

reg [131:0] pwr_status_ff;
reg [15:0] main_pwr_num_ff;
reg [7:0]  index;        // 0-97的索引
reg [131:0] temp_map;
reg [1:0]  state;
reg input_changed;       // 输入变化标志

localparam	IDLE = 2'd0, 
			PROCESSING = 2'd1, 
			DONE = 2'd2;

// 输入寄存器
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pwr_status_ff <= 0;
        main_pwr_num_ff <= 0;
        input_changed <= 0;
    end else begin
        // 检测输入变化
        input_changed <= ((pwr_status != pwr_status_ff) || (main_pwr_num != main_pwr_num_ff));
        pwr_status_ff <= pwr_status;
        main_pwr_num_ff <= main_pwr_num;
    end
end

// 状态机控制
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state <= IDLE;
        index <= 0;
        temp_map <= 0;
        pwr_map <= 0;
        map_ready <= 0;
    end else begin
        case (state)
            IDLE: begin
                map_ready <= 0;  // 处理开始，撤销就绪
                if (main_pwr_num > 0) begin
                    state <= PROCESSING;
                    index <= 0;
                    temp_map <= 0;
                end else begin
                    pwr_map <= 0;
                    map_ready <= 1;  // 输入为0，直接输出全0
                end
            end
            
            PROCESSING: begin
                map_ready <= 0;
                if (index < 132) begin
                    // 低位优先：前main_pwr_num个低位输出原始状态
                    if (index < main_pwr_num_ff) begin
                        temp_map[index] <= pwr_status_ff[index];
                    end else begin
                        temp_map[index] <= 1'b0;
                    end
                    index <= index + 1;
                end else begin
                    state <= DONE;
                    // 生成最终映射
                    pwr_map <= {pwr_status_ff[131:124], temp_map[123:0]};
                    map_ready <= 1;  // 处理完成，输出就绪
                end
            end
            
            DONE: begin
                // 保持输出，直到输入变化
                if (input_changed) begin
                    state <= IDLE;
                    map_ready <= 0;  // 准备重新处理
                end
            end
        endcase
    end
end

endmodule