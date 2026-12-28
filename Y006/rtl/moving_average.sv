/*
 * Runtime configurable moving average filter
 *
 * Supported window sizes:
 * 1, 2, 4, 8, 16, 32, 64
 *
 * Invalid window_size_cfg values are changed to 4.
 */
module moving_average (
    input               clk_100m,
    input               rst_n,

    input       [7:0]   window_size_cfg,
    input               window_size_cfg_valid,

    input       [15:0]  adc_value_ch0,
    input               adc_value_ch0_valid,
    input       [15:0]  adc_value_ch1,
    input               adc_value_ch1_valid,

    output reg  [15:0]  adc_aver_ch0,
    output reg          adc_aver_ch0_valid,
    output reg  [15:0]  adc_aver_ch1,
    output reg          adc_aver_ch1_valid
);

    localparam [7:0] DEFAULT_WINDOW_SIZE = 8'd4;

    // 16 bit ADC x 64 samples，22 bit足够
    reg [15:0] ch0_buffer [0:63];
    reg [15:0] ch1_buffer [0:63];

    reg [21:0] ch0_sum;
    reg [21:0] ch1_sum;

    reg [7:0]  window_size;
    reg [2:0]  window_shift;

    reg [7:0]  ch0_count;
    reg [7:0]  ch1_count;

    // 环形缓存写指针，0~63
    reg [5:0]  ch0_wr_ptr;
    reg [5:0]  ch1_wr_ptr;

    integer i;
    integer j;

    /*
     * 窗口配置
     *
     * window_size = 2^window_shift
     *
     * 例如：
     * window_size = 8，window_shift = 3
     * average = sum >> 3
     */
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            window_size  <= DEFAULT_WINDOW_SIZE;
            window_shift <= 3'd2;
        end
        else if (window_size_cfg_valid) begin
            case (window_size_cfg)
                8'd1: begin
                    window_size  <= 8'd1;
                    window_shift <= 3'd0;
                end

                8'd2: begin
                    window_size  <= 8'd2;
                    window_shift <= 3'd1;
                end

                8'd4: begin
                    window_size  <= 8'd4;
                    window_shift <= 3'd2;
                end

                8'd8: begin
                    window_size  <= 8'd8;
                    window_shift <= 3'd3;
                end

                8'd16: begin
                    window_size  <= 8'd16;
                    window_shift <= 3'd4;
                end

                8'd32: begin
                    window_size  <= 8'd32;
                    window_shift <= 3'd5;
                end

                8'd64: begin
                    window_size  <= 8'd64;
                    window_shift <= 3'd6;
                end

                default: begin
                    // 非法值默认使用 4 点窗口
                    window_size  <= DEFAULT_WINDOW_SIZE;
                    window_shift <= 3'd2;
                end
            endcase
        end
    end

    /*
     * 通道 0
     */
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            ch0_sum            <= 22'd0;
            ch0_count          <= 8'd0;
            ch0_wr_ptr         <= 6'd0;
            adc_aver_ch0       <= 16'd0;
            adc_aver_ch0_valid <= 1'b0;

            for (i = 0; i < 64; i = i + 1) begin
                ch0_buffer[i] <= 16'd0;
            end
        end
        else begin
            adc_aver_ch0_valid <= 1'b0;

            // 窗口改变后重新积累数据
            if (window_size_cfg_valid) begin
                ch0_sum    <= 22'd0;
                ch0_count  <= 8'd0;
                ch0_wr_ptr <= 6'd0;
            end
            else if (adc_value_ch0_valid) begin

                if (ch0_count < window_size) begin
                    // 窗口还没有填满
                    ch0_sum            <= ch0_sum + adc_value_ch0;
                    ch0_buffer[ch0_wr_ptr] <= adc_value_ch0;

                    if (ch0_wr_ptr == (window_size - 1'b1))
                        ch0_wr_ptr <= 6'd0;
                    else
                        ch0_wr_ptr <= ch0_wr_ptr + 1'b1;

                    ch0_count <= ch0_count + 1'b1;

                    // 收满窗口后输出第一次平均值
                    if (ch0_count == (window_size - 1'b1)) begin
                        adc_aver_ch0       <= (ch0_sum + adc_value_ch0)
                                             >> window_shift;
                        adc_aver_ch0_valid <= 1'b1;
                    end
                end
                else begin
                    // 已满窗口：新值加入，最旧值移除
                    ch0_sum <= ch0_sum
                             + adc_value_ch0
                             - ch0_buffer[ch0_wr_ptr];

                    ch0_buffer[ch0_wr_ptr] <= adc_value_ch0;

                    if (ch0_wr_ptr == (window_size - 1'b1))
                        ch0_wr_ptr <= 6'd0;
                    else
                        ch0_wr_ptr <= ch0_wr_ptr + 1'b1;

                    adc_aver_ch0 <= (ch0_sum
                                   + adc_value_ch0
                                   - ch0_buffer[ch0_wr_ptr])
                                   >> window_shift;

                    adc_aver_ch0_valid <= 1'b1;
                end
            end
        end
    end

    /*
     * 通道 1
     */
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            ch1_sum            <= 22'd0;
            ch1_count          <= 8'd0;
            ch1_wr_ptr         <= 6'd0;
            adc_aver_ch1       <= 16'd0;
            adc_aver_ch1_valid <= 1'b0;

            for (j = 0; j < 64; j = j + 1) begin
                ch1_buffer[j] <= 16'd0;
            end
        end
        else begin
            adc_aver_ch1_valid <= 1'b0;

            // 窗口改变后重新积累数据
            if (window_size_cfg_valid) begin
                ch1_sum    <= 22'd0;
                ch1_count  <= 8'd0;
                ch1_wr_ptr <= 6'd0;
            end
            else if (adc_value_ch1_valid) begin

                if (ch1_count < window_size) begin
                    // 窗口还没有填满
                    ch1_sum            <= ch1_sum + adc_value_ch1;
                    ch1_buffer[ch1_wr_ptr] <= adc_value_ch1;

                    if (ch1_wr_ptr == (window_size - 1'b1))
                        ch1_wr_ptr <= 6'd0;
                    else
                        ch1_wr_ptr <= ch1_wr_ptr + 1'b1;

                    ch1_count <= ch1_count + 1'b1;

                    // 收满窗口后输出第一次平均值
                    if (ch1_count == (window_size - 1'b1)) begin
                        adc_aver_ch1       <= (ch1_sum + adc_value_ch1)
                                             >> window_shift;
                        adc_aver_ch1_valid <= 1'b1;
                    end
                end
                else begin
                    // 已满窗口：新值加入，最旧值移除
                    ch1_sum <= ch1_sum
                             + adc_value_ch1
                             - ch1_buffer[ch1_wr_ptr];

                    ch1_buffer[ch1_wr_ptr] <= adc_value_ch1;

                    if (ch1_wr_ptr == (window_size - 1'b1))
                        ch1_wr_ptr <= 6'd0;
                    else
                        ch1_wr_ptr <= ch1_wr_ptr + 1'b1;

                    adc_aver_ch1 <= (ch1_sum
                                   + adc_value_ch1
                                   - ch1_buffer[ch1_wr_ptr])
                                   >> window_shift;

                    adc_aver_ch1_valid <= 1'b1;
                end
            end
        end
    end

endmodule