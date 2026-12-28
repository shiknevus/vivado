/*
仿真通过    2025.12.27    luhaiyang
斜坡控制平滑上升，直接下降
*/
module psm_ramp (
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [  31:0]         quotient                   ,
    input                               div_ramp_valid             ,
    input              [  15:0]         main_pwr_num               ,
    input              [  131:0]         pwr_map                    ,// 健康模块映射
    input              [  31:0]         ramp_data                  ,//过渡时间设置，单位10us
    input              [   7:0]         skip_idx                   ,
    input                               sync_flag                  ,
    
    output reg                          ramp_busy                  ,
    output             [  131:0]         ramp_switch_states          // 开关状态
);

//-------------------------- 输入信号寄存 -------------------------------
reg                    [  31:0]         quotient_r                 ;
reg                                     div_ramp_valid_r           ;
reg                    [  131:0]         pwr_map_r                  ;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        quotient_r        <= 0;
        div_ramp_valid_r  <= 0;
        pwr_map_r         <= 0;
    end
    else begin
        quotient_r        <= (quotient - quotient[15:2]);
		// quotient_r        <= quotient;
        div_ramp_valid_r  <= div_ramp_valid;
        pwr_map_r         <= pwr_map;
    end
end

//-------------------------- 主要信号定义 -------------------------------
reg                    [   7:0]         current_modules            ;// 当前模块数量
reg                    [   7:0]         target_modules             ;// 目标模块数量
reg                    [   2:0]         ramp_state                 ;// 主状态机
reg                                     rise_flag                  ;// 升压标志
reg                    [  31:0]         timer                      ;// 持续累加的计时器（绝对时间基准）
reg                    [  31:0]         current_cycle_num          ;// 当前周期值（绝对时间点）
reg                                     calc_start                 ;// 开始计算
wire                                    calc_done                  ;// 计算完成
wire                   [  15:0]         calc_cycle_num             ;// 计算的周期值
wire                   [  31:0]         calc_num                   ;
reg                                     rd_en                      ;// fifo读使能
reg                    [   7:0]         extra_modules              ;// 需要变化的模块数量
reg                    [   7:0]         modules_updated            ;// 已更新的模块数量
reg                                     module_add                 ;// 增加一个模块
reg                                     module_remove              ;// 减少一个模块
wire                                    switch_update_done         ;// 开关更新完成
reg                                     calc_done_seen             ;// calc_done已看到
reg                                     switch_done_seen           ;// switch_update_done已看到
reg                    [   3:0]         cnt_fifo_rst_n             ;
reg                                     fifo_rst_n                 ;
reg                                     processing_flag            ;// 正在处理标志，防止重复触发
reg                    [   7:0]         last_processed_target      ;// 上次处理的目标值
reg                                     initial_switch_update      ;// 初始开关更新标志
reg                    [   7:0]         remove_counter             ;// 减少操作计数器
wire                   [  47:0]         calc_num_t                 ;

localparam [2:0]
    IDLE        = 3'd0,                                             // 空闲状态
    WAIT_BOTH   = 3'd1,                                             // 等待两个完成信号
    COUNTING    = 3'd2,                                             // 计数状态
    WAIT_SWITCH = 3'd3,                                             // 等待开关操作完成
    FIFO_RST    = 3'd4,
    REMOVE_LOOP = 3'd5;                                             // 减少操作的循环状态

// 斜坡忙标志
assign    calc_num = calc_num_t[31:0];
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        ramp_busy <= 0;
    end
    else if (!sync_flag) begin
        ramp_busy <= 0;
    end
    else if (ramp_state) begin
        ramp_busy <= 1;
    end
    else begin
        ramp_busy <= 0;
    end
end


// 计算需要变化的模块数量和方向
reg                    [   7:0]         pending_extra_modules      ;// 待处理的额外模块数量
reg                                     pending_rise_flag          ;// 待处理的上升标志
reg                    [   7:0]         pending_target_modules     ;// 待处理的目标值

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pending_extra_modules <= 0;
        pending_rise_flag <= 0;
        pending_target_modules <= 0;
        processing_flag <= 0;
        last_processed_target <= 0;
    end
    else if (!sync_flag) begin
        pending_extra_modules <= 0;
        pending_rise_flag <= 0;
        pending_target_modules <= 0;
        processing_flag <= 0;
        last_processed_target <= 0;
    end
    else begin
        // 当不在处理中且有新的有效输入时
        if (!processing_flag && div_ramp_valid_r) begin
            // 只有当目标值与当前值不同时才触发
            if (quotient_r != current_modules) begin
                pending_target_modules <= quotient_r;
                last_processed_target <= quotient_r;                // 记录本次处理的目标值
                
                if (quotient_r >= current_modules) begin
                    pending_rise_flag <= 1;
                    pending_extra_modules <= quotient_r - current_modules;
                end
                else begin
                    pending_rise_flag <= 0;
                    pending_extra_modules <= current_modules - quotient_r;
                end
                processing_flag <= 1;                               // 开始处理
            end
        end
        // 处理完成，复位标志
        else if (ramp_state == IDLE && extra_modules == 0) begin
            processing_flag <= 0;
        end
    end
end

// 主状态机
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        ramp_state <= IDLE;
        calc_start <= 0;
        rd_en <= 0;
        timer <= 0;
        current_cycle_num <= 0;
        module_add <= 0;
        module_remove <= 0;
        modules_updated <= 0;
        calc_done_seen <= 0;
        switch_done_seen <= 0;
        current_modules <= 0;
        cnt_fifo_rst_n <= 0;
        fifo_rst_n <= 0;
        initial_switch_update <= 0;
        remove_counter <= 0;
        extra_modules <= 0;
        rise_flag <= 0;
        target_modules <= 0;
    end
    else if (!sync_flag) begin
        ramp_state <= IDLE;
        calc_start <= 0;
        rd_en <= 0;
        timer <= 0;
        current_cycle_num <= 0;
        module_add <= 0;
        module_remove <= 0;
        modules_updated <= 0;
        calc_done_seen <= 0;
        switch_done_seen <= 0;
        current_modules <= 0;
        cnt_fifo_rst_n <= 0;
        fifo_rst_n <= 0;
        initial_switch_update <= 0;
        remove_counter <= 0;
        extra_modules <= 0;
        rise_flag <= 0;
        target_modules <= 0;
    end
    else begin
        // 默认值
        calc_start <= 0;
        rd_en <= 0;
        module_add <= 0;
        module_remove <= 0;
        initial_switch_update <= 0;
        
        case (ramp_state)
            IDLE: begin
                // timer只在IDLE状态清零，作为绝对时间基准
                timer <= 0;
                current_cycle_num <= 0;
                fifo_rst_n <= 1;
                modules_updated <= 0;
                calc_done_seen <= 0;
                switch_done_seen <= 0;
                remove_counter <= 0;
                current_modules <= current_modules;
                
                // 直接检查是否有模块需要变化
                if (processing_flag) begin
                    // 只在IDLE状态下一次性地从pending值更新到工作值
                    extra_modules <= pending_extra_modules;
                    rise_flag <= pending_rise_flag;
                    target_modules <= pending_target_modules;
                    
                    if (pending_rise_flag) begin
                        // 增加操作
                        ramp_state <= WAIT_BOTH;
                        calc_start <= 1;                            // 启动计算
                        // 对于第一次初始化，设置switch_done_seen为1，避免等待
                        initial_switch_update <= 1;
                    end
                    else begin
                        // 减少操作
                        ramp_state <= REMOVE_LOOP;
                        module_remove <= 1;                         // 立即发出第一个减少脉冲
                    end
                end
            end
            
            WAIT_BOTH: begin
                calc_start <= 0;                                    // 确保calc_start只持续一个周期
                // 如果是第一次初始化，立即跳过等待
                if (initial_switch_update) begin
                    switch_done_seen <= 1;
                end
                
                // 检测两个完成信号
                if (calc_done) calc_done_seen <= 1;
                if (switch_update_done) switch_done_seen <= 1;
                
                if (calc_done_seen && switch_done_seen) begin
                    // FWFT FIFO：第一个数据已经在calc_cycle_num端口有效
                    current_cycle_num <= calc_num;
                    
                    // 如果还有更多数据，预读取下一个周期值
                    if (extra_modules > 1) begin
                        rd_en <= 1;
                    end
                    
                    ramp_state <= COUNTING;
                end
            end
            
            COUNTING: begin
                // timer持续累加，作为绝对时间基准，只在IDLE状态清零
                timer <= timer + 1;
                
                // 检查是否达到当前绝对时间点
                if (timer >= current_cycle_num) begin
                    if (modules_updated >= extra_modules) begin
                        // 所有增加操作完成，清除变化数量
                        extra_modules <= 0;
                        ramp_state <= FIFO_RST;
                    end
                    else begin
                        ramp_state <= WAIT_SWITCH;
                        module_add <= 1;                            // 产生增加脉冲信号
                    end
                end
            end
            
            WAIT_SWITCH: begin
                timer <= timer + 1;
                if (switch_update_done) begin
                    // 更新当前模块数量
                    current_modules <= current_modules + 1;
                    modules_updated <= modules_updated + 1;

                    // 修复：检查是否还有更多模块需要增加
                    if (modules_updated < extra_modules) begin
                        // 读取下一个时间点
                        current_cycle_num <= calc_num;
                        if (modules_updated < (extra_modules - 1)) begin
                            rd_en <= 1;
                        end
                        ramp_state <= COUNTING;
                    end
                    else begin
                        // 所有增加操作完成
                        extra_modules <= 0;                         // 清除变化数量
                        ramp_state <= FIFO_RST;
                    end
                end
            end
            
            REMOVE_LOOP: begin
                if (switch_update_done) begin
                    // 更新当前模块数量
                    current_modules <= current_modules - 1;
                    remove_counter <= remove_counter + 1;
                    
                    // 检查是否还需要移除更多模块
                    if (remove_counter < (extra_modules - 1)) begin
                        module_remove <= 1;                         // 继续发出减少脉冲
                        // 保持在REMOVE_LOOP状态
                    end
                    else begin
                        // 所有减少操作完成
                        extra_modules <= 0;                         // 清除变化数量
                        ramp_state <= IDLE;
                    end
                end
                else if (~module_remove) begin
                    // 确保减少脉冲只在需要时发出
                    module_remove <= 1;
                end
            end

            FIFO_RST : begin
                if (cnt_fifo_rst_n >= 4'he) begin
                    cnt_fifo_rst_n <= 0;
                    fifo_rst_n <= 1;
                    ramp_state <= IDLE;
                end
                else begin
                    cnt_fifo_rst_n <= cnt_fifo_rst_n + 1;
                    fifo_rst_n <= 0;
                end
            end
            
            default: ramp_state <= IDLE;
        endcase
    end
end

// ramp_ctrl模块实例化
ramp_ctrl ramp_ctrl_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .pwr_map                           (pwr_map_r                 ),
    .main_pwr_num                      (main_pwr_num              ),
    .div_ramp_valid                    (div_ramp_valid            ),// 只有quotient变化时才初始化
    .current_modules                   (current_modules           ),
    .module_add                        (module_add                ),
    .module_remove                     (module_remove             ),
    .skip_idx                          (skip_idx                  ),

    .desired_switch_states             (ramp_switch_states        ),
    .switch_update_done                (switch_update_done        ) 
);

// 算术序列计算模块实例化（只用于增加操作）
arithmetic arithmetic_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (~(~rst_n || ~fifo_rst_n)  ),
    .input_n                           (extra_modules             ),
    .calc_start                        (calc_start                ),
    .rd_en                             (rd_en                     ),

    .calc_cycle_num                    (calc_cycle_num            ),
    .calc_done                         (calc_done                 ) 
);

a32_b16_multiplier ramp_cycle_calc (
    .CLK                               (clk_100m                  ),// input wire CLK
    .A                                 (ramp_data                 ),// input wire [31 : 0] A
    .B                                 (calc_cycle_num            ),// input wire [15 : 0] B
    .SCLR                              (~rst_n                    ),// input wire SCLR
    .P                                 (calc_num_t                ) // output wire [47 : 0] P
);

endmodule