//仿真通过	2025.11.25	luhaiyang
module arithmetic (
    input  		        clk_100m,
    input  		        rst_n,
    input  		 [7:0]  input_n,
    input  		        calc_start,
    input  		        rd_en,
    
    output 		 [15:0]  calc_cycle_num,
    output              fifo_empty,
    output reg          calc_done
);

parameter TEN_US = 1000;        // 10us基值（对应COE文件的缩放因子1000）
parameter FACTOR_10US = 1;      // 时间缩放因子，配置升降时间，单位10us

// ROM接口信号
wire [14:0] rom_addr;
wire [9:0]  rom_data;

// 控制信号
reg [7:0] n_reg;
reg [7:0] counter;        // 同时用作计数器和k值
reg [15:0] prev_result;
reg       valid;
reg       rom_data_valid; // ROM数据有效标志

// 状态机定义
localparam IDLE      = 2'd0;
localparam SEND_ADDR = 2'd1;  // 发送地址状态
localparam PROCESS_DATA = 2'd2; // 处理数据状态
reg [1:0] current_state;

// ROM地址计算: addr = n * 132 + k (k就是counter)
assign rom_addr = (n_reg << 7) + (n_reg << 2) + counter;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        valid <= 1'b0;
        calc_done <= 1'b0;
        counter <= 8'd0;
        n_reg <= 8'd0;
        prev_result <= 16'd0;
        rom_data_valid <= 1'b0;
        current_state <= IDLE;
    end else begin
        valid <= 1'b0;
        calc_done <= 1'b0;
        rom_data_valid <= 1'b0;
        
        case (current_state)
            IDLE: begin
                if (calc_start) begin
                    n_reg <= input_n;
                    counter <= 8'd0;
                    prev_result <= 16'd0;
                    
                    // n=0特殊处理：直接完成
                    if (input_n == 8'd0) begin
                        calc_done <= 1'b1;
                        current_state <= IDLE;
                    end else begin
                        // 进入发送地址状态
                        current_state <= SEND_ADDR;
                    end
                end
            end
            
            SEND_ADDR: begin
                // 发送地址后等待1个周期
                rom_data_valid <= 1'b1;  // 标记下一个周期ROM数据有效
                current_state <= PROCESS_DATA;
            end
            
            PROCESS_DATA: begin
                if (rom_data_valid) begin
                    // 此时rom_data是有效的（延迟1周期后的数据）
                    if (rom_data > TEN_US - 1) begin
                        prev_result <= TEN_US - 1;
                    end else if (counter == 8'd0) begin
                        // 第一个点：至少为1
                        prev_result <= (rom_data < 1) ? 1 : rom_data;
                    end else begin
                        // 后续点：至少比前一个点大1
                        prev_result <= (rom_data <= prev_result) ? prev_result + 1 : rom_data;
                    end
                    
                    valid <= 1'b1;
                    counter <= counter + 1'b1;
                    
                    // 检查是否还有下一个点
                    if (counter < n_reg - 1) begin
                        // 启动下一个ROM读取
                        current_state <= SEND_ADDR;
                    end else begin
                        // 所有点处理完成
                        calc_done <= 1'b1;
                        current_state <= IDLE;
                    end
                end
            end
            
            default: current_state <= IDLE;
        endcase
    end
end

// ROM实例化（1周期延迟）
rom rom_inst (
  .clka(clk_100m),    // input wire clka
  .addra(rom_addr),  // input wire [14 : 0] addra
  .douta(rom_data)   // output wire [9 : 0] douta
);

// FIFO实例化
fifo fifo_inst (
    .clk(clk_100m),
    .srst(~rst_n),
    .din(prev_result * FACTOR_10US),
    .wr_en(valid),
    .rd_en(rd_en),
    .dout(calc_cycle_num),
    .full(),
    .empty(fifo_empty)
);

endmodule