module iic_drv(
    input           clk_100m    ,
    input           rst_n       ,
    input           iic_start   ,   // 开始信号脉冲
    input   [3:0]   byte_num    ,   // 发送的字节数 (1~16)
    input   [7:0]   byte1_data  ,
    input   [7:0]   byte2_data  ,
    input   [7:0]   byte3_data  ,
    input   [7:0]   byte4_data  ,
    input   [7:0]   byte5_data  ,
    input   [7:0]   byte6_data  ,
    input   [7:0]   byte7_data  ,
    input   [7:0]   byte8_data  ,
    input   [7:0]   byte9_data  ,
    input   [7:0]   byte10_data ,
    input   [7:0]   byte11_data ,
    input   [7:0]   byte12_data ,
    input   [7:0]   byte13_data ,
    input   [7:0]   byte14_data ,
    input   [7:0]   byte15_data ,
    input   [7:0]   byte16_data ,

	output	reg		iic_busy	,
    output  reg     iic_done    ,
    output  reg     iic_scl     ,
    inout           iic_sda
);

//========================================================================
// 参数定义
//========================================================================
localparam  HALF_CYCLE = 125;            // 100MHz -> 400kHz, 半周期计数 125 (1250ns)
localparam  CNT_MAX    = HALF_CYCLE - 1; // 0~124

// I2C 状态机
localparam  IDLE        = 0;
localparam  START       = 1;
localparam  SEND_BIT_L  = 2;   // 每个位: SCL低电平阶段
localparam  SEND_BIT_H  = 3;   // 每个位: SCL高电平阶段
localparam  ACK_BIT_L   = 4;   // ACK位: SCL低电平阶段 (释放SDA)
localparam  ACK_BIT_H   = 5;   // ACK位: SCL高电平阶段 (采样SDA)
localparam  STOP        = 6;
localparam  DONE        = 7;

//========================================================================
// 信号定义
//========================================================================
reg  [2:0]  state, next_state;
reg  [15:0]  half_cnt;           // 半周期计数器 0~124
reg  [3:0]  byte_cnt;           // 已发送字节计数器
reg  [2:0]  bit_cnt;            // 当前字节内的位计数器 (0~7)
reg  [7:0]  shift_data;         // 待发送数据移位寄存器
reg         sda_out;            // SDA输出数据
reg         sda_oe;             // SDA输出使能 (1:输出, 0:高阻输入)
reg         nack_flag;          // 收到NACK标志
reg  [3:0]  byte_num_reg;       // 锁存的字节数
reg  [7:0]  data_buf [0:15];    // 锁存的16字节数据

wire        sda_in = iic_sda;   // SDA输入



//========================================================================
// 锁存输入数据 (在启动时刻)
//========================================================================
integer i;
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n) begin
        byte_num_reg <= 4'd0;
        for(i=0; i<16; i=i+1)
            data_buf[i] <= 8'd0;
    end
    else if(iic_start && !iic_busy) begin
        byte_num_reg <= byte_num;
        data_buf[0]  <= byte1_data;
        data_buf[1]  <= byte2_data;
        data_buf[2]  <= byte3_data;
        data_buf[3]  <= byte4_data;
        data_buf[4]  <= byte5_data;
        data_buf[5]  <= byte6_data;
        data_buf[6]  <= byte7_data;
        data_buf[7]  <= byte8_data;
        data_buf[8]  <= byte9_data;
        data_buf[9]  <= byte10_data;
        data_buf[10] <= byte11_data;
        data_buf[11] <= byte12_data;
        data_buf[12] <= byte13_data;
        data_buf[13] <= byte14_data;
        data_buf[14] <= byte15_data;
        data_buf[15] <= byte16_data;
    end
end

//========================================================================
// 状态机: 时序逻辑
//========================================================================
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n)
        state <= IDLE;
    else
        state <= next_state;
end

//========================================================================
// 状态机: 组合逻辑 + 计数器
//========================================================================
always @(*) begin
    next_state = state;
    case(state)
        IDLE: begin
            if(iic_start && !iic_busy)
                next_state = START;
            else
                next_state = IDLE;
        end

        START: begin
            if(half_cnt == CNT_MAX)
                next_state = SEND_BIT_L;
            else
                next_state = START;
        end

        SEND_BIT_L: begin
            if(half_cnt == CNT_MAX)
                next_state = SEND_BIT_H;
            else
                next_state = SEND_BIT_L;
        end

        SEND_BIT_H: begin
            if(half_cnt == CNT_MAX) begin
                if(bit_cnt == 3'd7)          // 8个数据位发送完毕
                    next_state = ACK_BIT_L;
                else
                    next_state = SEND_BIT_L;
            end else
                next_state = SEND_BIT_H;
        end

        ACK_BIT_L: begin
            if(half_cnt == CNT_MAX)
                next_state = ACK_BIT_H;
            else
                next_state = ACK_BIT_L;
        end

        ACK_BIT_H: begin
            if(half_cnt == CNT_MAX) begin
                if(nack_flag)                   // 收到NACK, 提前终止
                    next_state = STOP;
                else if(byte_cnt == byte_num_reg - 1)   // 所有字节发送完毕
                    next_state = STOP;
                else
                    next_state = SEND_BIT_L;    // 继续下一个字节
            end else
                next_state = ACK_BIT_H;
        end

        STOP: begin
            if(half_cnt == CNT_MAX)
                next_state = DONE;
            else
                next_state = STOP;
        end

        DONE: begin
            next_state = IDLE;
        end

        default: next_state = IDLE;
    endcase
end

//========================================================================
// 计数器 half_cnt 及 状态相关控制信号
//========================================================================
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n)
        half_cnt <= 0;
    else if(state == IDLE)
        half_cnt <= 0;
    else if(state == DONE)
        half_cnt <= 0;
    else begin
        if(half_cnt == CNT_MAX)
            half_cnt <= 0;
        else
            half_cnt <= half_cnt + 1'b1;
    end
end

// 字节计数、位计数、移位寄存器、NACK标志
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n) begin
        byte_cnt  <= 4'd0;
        bit_cnt   <= 3'd0;
        shift_data <= 8'd0;
    end
    else case(state)
        IDLE: begin
            byte_cnt  <= 4'd0;
            bit_cnt   <= 3'd0;
        end

        START: begin
            if(half_cnt == CNT_MAX) begin
                // 加载第一个字节数据
                shift_data <= data_buf[0];
                bit_cnt <= 3'd0;
                byte_cnt <= 4'd0;
            end
        end

        SEND_BIT_H: begin
            if(half_cnt == CNT_MAX) begin
                if(bit_cnt == 3'd7) begin
                    // 8位发送完成, 准备ACK
                    bit_cnt <= 3'd0;
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                    shift_data <= {shift_data[6:0], 1'b0};  // 左移, 最高位先发
                end
            end
        end

        ACK_BIT_H: begin
            if(half_cnt == CNT_MAX) begin
                if(!nack_flag) begin
                    if(byte_cnt == byte_num_reg - 1) begin
                        // 所有字节完成
                    end else begin
                        byte_cnt <= byte_cnt + 1'b1;
                        shift_data <= data_buf[byte_cnt + 1'b1];
                        bit_cnt <= 3'd0;
                    end
                end
            end
        end

        ACK_BIT_L: begin
            // 采样NACK (在ACK_BIT_H中完成)
        end
    endcase
end

// 采样ACK (在ACK_BIT_H的上升沿读取)
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n)
        nack_flag <= 1'b0;
    else if(state == ACK_BIT_H && half_cnt == (CNT_MAX >> 1)) begin   // 在SCL高电平中间采样
        if(sda_in == 1'b1)   // 从机未拉低SDA -> NACK
            nack_flag <= 1'b1;
        else
            nack_flag <= 1'b0;
    end
    else if(state == IDLE)
        nack_flag <= 1'b0;
end

//========================================================================
// 输出控制: iic_scl, sda_oe, sda_out, iic_busy, iic_done
//========================================================================
always @(posedge clk_100m or negedge rst_n) begin
    if(!rst_n) begin
        iic_scl <= 1'b1;
        sda_oe  <= 1'b1;
        sda_out <= 1'b1;
        iic_busy    <= 1'b0;
        iic_done<= 1'b0;
    end
    else begin
        // 默认值
        iic_done <= 1'b0;
        case(state)
            IDLE: begin
                iic_scl <= 1'b1;
                sda_oe  <= 1'b1;
                sda_out <= 1'b1;
                iic_busy    <= 1'b0;
                if(iic_start && !iic_busy)
                    iic_busy <= 1'b1;
            end

            START: begin
                iic_busy <= 1'b1;
                iic_scl <= 1'b1;
                sda_oe <= 1'b1;
                if(half_cnt == 0)
                    sda_out <= 1'b0;   // SDA拉低, 产生起始条件
                else
                    sda_out <= sda_out;
            end

            SEND_BIT_L: begin
                iic_busy <= 1'b1;
                iic_scl <= 1'b0;       // SCL低电平
                sda_oe  <= 1'b1;
                if(half_cnt == 0) begin
                    // 在SCL低电平期间改变SDA
                    sda_out <= shift_data[7];   // 发送当前位的值 (MSB first)
                end
            end

            SEND_BIT_H: begin
                iic_busy <= 1'b1;
                iic_scl <= 1'b1;       // SCL高电平
                sda_oe  <= 1'b1;
                // SDA保持稳定
                sda_out <= sda_out;
            end

            ACK_BIT_L: begin
                iic_busy <= 1'b1;
                iic_scl <= 1'b0;       // SCL低电平
                sda_oe  <= 1'b0;       // 释放SDA, 准备读ACK
                sda_out <= 1'b1;       // 上拉
            end

            ACK_BIT_H: begin
                iic_busy <= 1'b1;
                iic_scl <= 1'b1;       // SCL高电平
                sda_oe  <= 1'b0;       // 继续释放SDA, 读取从机ACK
                sda_out <= 1'b1;
            end

			STOP: begin
			    iic_busy <= 1'b1;
			    sda_oe   <= 1'b1;
			    if(half_cnt == 0) begin
			        iic_scl <= 1'b0;
			        sda_out <= 1'b0;
			    end
			    else if(half_cnt == (CNT_MAX >> 1)) begin
			        iic_scl <= 1'b1;
			        sda_out <= 1'b0;
			    end
			    else if(half_cnt == CNT_MAX - 1) begin
			        iic_scl <= 1'b1;
			        sda_out <= 1'b1;
			    end
			    else begin
			        iic_scl <= iic_scl;
			        sda_out <= sda_out;
			    end
			end

            DONE: begin
                iic_busy    <= 1'b0;
                iic_scl <= 1'b1;
                sda_oe  <= 1'b1;
                sda_out <= 1'b1;
                iic_done<= 1'b1;
            end

            default: begin
                iic_scl <= 1'b1;
                sda_oe  <= 1'b1;
                sda_out <= 1'b1;
                iic_busy    <= 1'b0;
            end
        endcase
    end
end

//========================================================================
// 三态SDA输出
//========================================================================
assign iic_sda = sda_oe ? sda_out : 1'bz;

endmodule