module linear_ctrl(
    input                               clk_100m                   ,// 100MHz系统时钟
    input                               rst_n                      ,// 异步复位，低电平有效
    input                               sync_flag                  ,// 调节使能信号
    input                               ramp_busy                  ,// 爬坡忙信号
    input                               enable                     ,// 闭环使能信号，高电平有效
    input              [  31:0]         target_vol                 ,// 目标电压
    input              [  31:0]         feedback_vol               ,// ADC反馈电压
    input                               feedback_valid             ,// 反馈数据有效信号
    input              [  15:0]         limit_delta                ,// 动态限幅，保留接口
    input              [  15:0]         step_size                  ,// 原步长配置，保留接口
    input              [  31:0]         dead_zone                  ,// 高16位下降死区，低16位上升死区

    output reg         [  31:0]         ctrl_vol                   ,// 控制输出电压
    output reg                          ctrl_valid                  // 控制输出有效信号
);

localparam [31:0] FIXED_STEP          = 32'd400;
localparam [31:0] FIXED_MODE_THRESHOLD = 32'd1600;

localparam IDLE     = 1'b0;
localparam DIV_WAIT = 1'b1;

reg                                     state                      ;
reg                                     fixed_step_mode            ;

reg                    [  31:0]         error_latched              ;
reg                                     direction_latched          ;
reg                    [  15:0]         increase_dead_latched      ;
reg                    [  15:0]         decrease_dead_latched      ;

reg                    [  31:0]         div_dividend               ;
reg                                     div_start                  ;

wire                                    div_aresetn                ;
wire                                    div_done                   ;
wire                   [  47:0]         div_out                    ;
wire                   [  31:0]         div_quotient               ;

wire                                    feedback_direction         ;
wire                   [  31:0]         feedback_error             ;

wire                   [  31:0]         dynamic_step_raw           ;
wire                   [  31:0]         dynamic_step               ;

wire                   [  32:0]         dynamic_increase_threshold ;
wire                   [  32:0]         dynamic_decrease_threshold ;
wire                   [  32:0]         fixed_increase_threshold   ;
wire                   [  32:0]         fixed_decrease_threshold   ;

// 保留旧仿真文件中的层次引用名称
wire                                    first_adjust_done          ;
assign first_adjust_done = fixed_step_mode;

// 当前反馈误差及调节方向
assign feedback_direction = (target_vol >= feedback_vol);

assign feedback_error = feedback_direction ?
                        (target_vol - feedback_vol) :
                        (feedback_vol - target_vol);

// 关闭闭环时复位除法器，清除尚未完成的除法结果
assign div_aresetn = rst_n && enable && sync_flag && !ramp_busy;

// div_gen_0输出高32位为商，低16位为余数
assign div_quotient = div_out[47:16];

// 商乘以400，使用移位加法实现
// 400 = 256 + 128 + 16
// div_quotient = error / 1600
// dynamic_step = floor(error / 1600) * 400
assign dynamic_step_raw = (div_quotient << 8) +
                          (div_quotient << 7) +
                          (div_quotient << 4);

// 动态步长最小为400
assign dynamic_step = (dynamic_step_raw >= FIXED_STEP) ?
                      dynamic_step_raw : FIXED_STEP;

// 动态步长调节门限
assign dynamic_increase_threshold =
       {1'b0, dynamic_step} + {17'd0, increase_dead_latched};

assign dynamic_decrease_threshold =
       {1'b0, dynamic_step} + {17'd0, decrease_dead_latched};

// 固定400步长调节门限
assign fixed_increase_threshold =
       {1'b0, FIXED_STEP} + {17'd0, dead_zone[15:0]};

assign fixed_decrease_threshold =
       {1'b0, FIXED_STEP} + {17'd0, dead_zone[31:16]};

// 主控制逻辑
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state                   <= IDLE;
        fixed_step_mode         <= 1'b0;
        error_latched           <= 32'd0;
        direction_latched       <= 1'b0;
        increase_dead_latched   <= 16'd0;
        decrease_dead_latched   <= 16'd0;
        div_dividend            <= 32'd0;
        div_start               <= 1'b0;
        ctrl_vol                <= 32'd0;
        ctrl_valid              <= 1'b0;
    end
    else if (!enable || !sync_flag || ramp_busy) begin
        state                   <= IDLE;
        fixed_step_mode         <= 1'b0;
        error_latched           <= 32'd0;
        direction_latched       <= 1'b0;
        increase_dead_latched   <= 16'd0;
        decrease_dead_latched   <= 16'd0;
        div_dividend            <= 32'd0;
        div_start               <= 1'b0;
        ctrl_vol                <= 32'd0;
        ctrl_valid              <= 1'b0;
    end
    else begin
        div_start  <= 1'b0;
        ctrl_valid <= 1'b0;

        case (state)
            IDLE: begin
                if (feedback_valid) begin
                    if (fixed_step_mode ||
                        (feedback_error < FIXED_MODE_THRESHOLD)) begin
                        // 一旦误差小于1600，永久进入固定400步长模式
                        fixed_step_mode <= 1'b1;

                        if (feedback_direction &&
                            ({1'b0, feedback_error} >=
                             fixed_increase_threshold)) begin
                            ctrl_vol   <= ctrl_vol + FIXED_STEP;
                            ctrl_valid <= 1'b1;
                        end
                        else if (!feedback_direction &&
                                 ({1'b0, feedback_error} >=
                                  fixed_decrease_threshold)) begin
                            if (ctrl_vol >= FIXED_STEP) begin
                                ctrl_vol   <= ctrl_vol - FIXED_STEP;
                                ctrl_valid <= 1'b1;
                            end
                            else if (ctrl_vol != 0) begin
                                ctrl_vol   <= 32'd0;
                                ctrl_valid <= 1'b1;
                            end
                        end
                    end
                    else begin
                        // 误差不小于1600，计算误差1/4的动态步长
                        error_latched         <= feedback_error;
                        direction_latched     <= feedback_direction;
                        increase_dead_latched <= dead_zone[15:0];
                        decrease_dead_latched <= dead_zone[31:16];
                        div_dividend          <= feedback_error;
                        div_start             <= 1'b1;
                        state                 <= DIV_WAIT;
                    end
                end
            end

            DIV_WAIT: begin
                if (div_done) begin
                    state <= IDLE;

                    // 根据锁存的反馈误差执行动态调节
                    if (direction_latched &&
                        ({1'b0, error_latched} >=
                         dynamic_increase_threshold)) begin
                        ctrl_vol   <= ctrl_vol + dynamic_step;
                        ctrl_valid <= 1'b1;
                    end
                    else if (!direction_latched &&
                             ({1'b0, error_latched} >=
                              dynamic_decrease_threshold)) begin
                        if (ctrl_vol >= dynamic_step) begin
                            ctrl_vol   <= ctrl_vol - dynamic_step;
                            ctrl_valid <= 1'b1;
                        end
                        else if (ctrl_vol != 0) begin
                            ctrl_vol   <= 32'd0;
                            ctrl_valid <= 1'b1;
                        end
                    end
                end
            end

            default: begin
                state <= IDLE;
            end
        endcase
    end
end

// 工程现有的32位无符号除法器
// 除数改为1600，用于计算误差的1/4并向下取400倍数
div_gen_0 div_gen_0_inst (
    .aclk                           (clk_100m          ),
    .aresetn                        (div_aresetn       ),
    .s_axis_divisor_tvalid          (1'b1              ),
    .s_axis_divisor_tdata           (16'd1600          ),
    .s_axis_dividend_tvalid         (div_start         ),
    .s_axis_dividend_tdata          (div_dividend      ),
    .m_axis_dout_tvalid             (div_done          ),
    .m_axis_dout_tdata              (div_out           )
);

endmodule