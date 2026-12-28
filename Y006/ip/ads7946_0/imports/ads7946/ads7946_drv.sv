module ads7946_drv (
    // 系统接口
    input wire              clk_160m,      // 160MHz系统时钟
    input wire              clk_160m_rstn,        // 复位信号，低电平有效
    input wire              enable,       // 使能连续转换，高电平有效
    
    // ADS7946硬件接口
    output reg              ch_sel,       // 通道选择输出，连接到CH SEL引脚
    output reg              cs_n,         // 片选信号，低电平有效
    output reg              sclk,         // 串行时钟，40MHz
    input wire              sdo,          // 串行数据输入，来自SDO引脚

    // 数据输出接口
    output reg              data_valid,   // 数据有效标志，每个转换完成输出一个脉冲
    output reg [13:0]       adc_data,     // 14位转换结果
    output reg              adc_channel    // 0：通道0   1：通道1
);

// 状态机定义
localparam IDLE      = 3'd0;
localparam WAIT_CS_L = 3'd1;
localparam CS_LOW    = 3'd2;
localparam WAIT_CS_H = 3'd3;
localparam CS_HIGH   = 3'd4;

parameter 	D_BEGIN = 0,
			D_HALF = 1,
			D_HHALF = 2,
			D_END = 3;

// 计数器定义
reg [5:0] sclk_cnt;          // SCLK计数器，0-39，用于产生40MHz时钟（80MHz/2）
reg [5:0] bit_cnt;           // 位计数器，记录已接收的位数
reg [2:0] state;             // 状态机状态
reg [15:0] shift_reg;        // 移位寄存器，接收16位数据
reg sample_done;             // 采样完成标志
reg cs_n_en;                 // CS_N使能信号
reg next_channel;            // 下一个要切换的通道
reg ch_sel_updated;          // 本帧通道是否已更新标志

// 产生40MHz SCLK (80MHz时钟分频)
always @(posedge clk_160m or negedge clk_160m_rstn) begin
    if (!clk_160m_rstn) begin
        sclk_cnt <= D_BEGIN;
        sclk <= 1'b0;
    end else if (!enable) begin
        sclk_cnt <= D_BEGIN;
        sclk <= 1'b0;
    end else begin
        sclk_cnt <= sclk_cnt + 1'b1;
        // 每两个时钟周期产生一个完整的SCLK周期
        if (sclk_cnt == D_END) begin
            sclk <= 1'b1;
        end else if (sclk_cnt == D_HALF) begin
            sclk <= 1'b0;
        end
        // 计数器循环0-39 (20个SCLK周期)
        if (sclk_cnt == D_END) begin
            sclk_cnt <= D_BEGIN;
        end
    end
end

// CS_N和CH_SEL控制信号生成
always @(posedge clk_160m or negedge clk_160m_rstn) begin
    if (!clk_160m_rstn) begin
        cs_n <= 1'b1;
        ch_sel <= 1'b0;
        bit_cnt <= 0;
        state <= IDLE;
        shift_reg <= 16'd0;
        data_valid <= 1'b0;
        adc_data <= 14'd0;
        adc_channel <= 1'b0;
        sample_done <= 1'b0;
        next_channel <= 1'b1;
        ch_sel_updated <= 1'b0;
    end else if (!enable) begin
        cs_n <= 1'b1;
        state <= IDLE;
        bit_cnt <= 0;
        data_valid <= 1'b0;
        sample_done <= 1'b0;
        ch_sel_updated <= 1'b0;
    end else begin
        // 默认值
        data_valid <= 1'b0;
        
        case (state)
            IDLE: begin
                // 等待开始新一轮采样
                cs_n <= 1'b1;
                bit_cnt <= 0;
                if (sclk_cnt == D_END) begin
                    state <= WAIT_CS_L;
                end
            end
            
            WAIT_CS_L: begin
                // 在SCLK低电平中间位置拉低CS_N，并复位通道更新标志
                if (sclk_cnt == D_HHALF) begin  // 约在低电平中间
                    cs_n <= 1'b0;
                    ch_sel_updated <= 1'b0;    // 新帧开始，复位标志
                    state <= CS_LOW;
                end
            end
            
            CS_LOW: begin
                cs_n <= 1'b0;
                // 在SCLK下降沿采样数据（接收16位数据）
                if (sclk_cnt == D_HALF) begin  // SCLK下降沿位置
                    shift_reg <= {shift_reg[15:0], sdo};
                    if (bit_cnt <= 6'd15) begin
                        bit_cnt <= bit_cnt + 1'b1;
                    end
                    
                    // 当接收完16位数据时（第16个下降沿）
                    if (bit_cnt == 6'd15) begin
                        sample_done <= 1'b1;
                    end
                end
                
                // 通道切换：在本帧第一个sclk_cnt == D_BEGIN时执行（即第一个SCLK高电平期间）
                if (!ch_sel_updated && sclk_cnt == D_BEGIN) begin
                    ch_sel <= next_channel;
                    ch_sel_updated <= 1'b1;
                end
                
                // 在第16个SCLK低电平中间拉高CS_N
                if (sample_done && (sclk_cnt == D_HHALF)) begin
                    cs_n <= 1'b1;
                    state <= WAIT_CS_H;
                    
                    // 提取前14位作为ADC数据
                    adc_data <= shift_reg[15:2];
                    adc_channel <= next_channel ? 1'b1 : 1'b0;  // 上一通道的数据
                    data_valid <= 1'b1;
                    
                    // 准备下一个通道
                    next_channel <= ~next_channel;
                    sample_done <= 1'b0;
                    bit_cnt <= 0;
                end
            end
            
            WAIT_CS_H: begin
                cs_n <= 1'b1;
                // 等待第20个SCLK的低电平中间位置
                if (sclk_cnt == D_HHALF) begin
                    state <= CS_HIGH;
                end
            end
            
            CS_HIGH: begin
                cs_n <= 1'b1;
                // 在下一个周期开始前等待
                if (sclk_cnt == D_END) begin
					if (bit_cnt <= 1) begin
						bit_cnt <= bit_cnt + 1;
					end
					else begin
						bit_cnt <= 0;
						state <= WAIT_CS_L;
					end
                end
            end
            
            default: begin
                state <= IDLE;
            end
        endcase
    end
end

endmodule