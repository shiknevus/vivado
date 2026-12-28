`timescale 1ns / 1ps

module ramp_ctrl (
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input              [  131:0]         pwr_map                    ,//电源模块使用图谱
    input              [15:0]           main_pwr_num,
    input                               div_ramp_valid             ,//缓升降开始
    input              [   7:0]         current_modules            ,//当前正在工作的模块数量
    input                               module_add                 ,//加一个电源
    input                               module_remove              ,//减一个电源
    input              [7:0]            skip_idx                   ,//跳过的前N个健康模块

    output reg         [  131:0]         desired_switch_states      ,
    output reg                          switch_update_done          //操作完成
);


localparam S_IDLE              = 4'd0;
localparam S_RESET_ALL         = 4'd1;  // 根据current_modules初始化
localparam S_WAIT              = 4'd2;  // 等待信号（包括重新开始）
localparam S_ADD_FIND          = 4'd3;  // 查找健康模块
localparam S_ADD_DO            = 4'd4;  // 执行添加
localparam S_REMOVE_DO         = 4'd5;  // 执行删除
localparam S_FIND_LAST         = 4'd6;  // 查找前一个开启的模块
localparam S_UPDATE_OUT        = 4'd7;  // 更新输出

reg [3:0] state;
reg [7:0] enabled_count;
reg [7:0] last_enabled_idx;  // 最后开启的模块索引
reg [7:0] search_idx;        // 搜索索引
reg [131:0] switch_temp;
reg [7:0] init_counter;      // 初始化计数器
reg [7:0] skip_counter;      // 跳过计数器
reg init_done;               // 初始化完成标志

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state <= S_IDLE;
        enabled_count <= 0;
        last_enabled_idx <= 0;
        search_idx <= 0;
        switch_temp <= {132{1'b0}};
        desired_switch_states <= {132{1'b0}};
        switch_update_done <= 1'b0;
        init_counter <= 0;
        skip_counter <= 0;
        init_done <= 0;
    end else begin
        switch_update_done <= 1'b0;
        
        case (state)
            S_IDLE: begin
                init_done <= 0;
                if (div_ramp_valid) begin
                    // 收到缓升降开始信号
                    state <= S_RESET_ALL;
                    search_idx <= skip_idx;  // 从skip_idx开始搜索
                    init_counter <= 0;
                    skip_counter <= 0;
                end
            end
            
            S_RESET_ALL: begin
                if (!init_done) begin
                    // 根据current_modules和skip_idx初始化
                    if (init_counter >= current_modules) begin
                        // 初始化完成
                        enabled_count <= current_modules;
                        state <= S_UPDATE_OUT;
                        init_done <= 1'b1;
                    end else if (search_idx >= 132) begin
                        // 索引超出范围，停止初始化
                        state <= S_UPDATE_OUT;
                        init_done <= 1'b1;
                    end else begin
                        // 处理跳过逻辑
                        if (skip_counter < skip_idx) begin
                            // 还在跳过阶段
                            if (search_idx >= 132) begin
                                search_idx <= 0;  // 回到开头
                            end else begin
                                search_idx <= search_idx + 1;
                            end
                            skip_counter <= skip_counter + 1;
                        end else begin
                            // 跳过完成，开始开启模块
                            if (pwr_map[search_idx] && !switch_temp[search_idx]) begin
                                // 找到健康的模块，开启它
                                switch_temp[search_idx] <= 1'b1;
                                last_enabled_idx <= search_idx;
                                init_counter <= init_counter + 1;
                                
                                // 查找下一个
                                if (search_idx >= 132) begin
                                    search_idx <= 0;
                                end else begin
                                    search_idx <= search_idx + 1;
                                end
                            end else begin
                                // 当前模块不健康或已开启，继续查找
                                if (search_idx >= 132) begin
                                    search_idx <= 0;
                                end else begin
                                    search_idx <= search_idx + 1;
                                end
                            end
                        end
                    end
                end
            end
            
            S_WAIT: begin
                // 在等待状态检测所有可能的信号
                if (div_ramp_valid) begin
                    // 收到新的缓升降开始信号，重新开始
                    state <= S_RESET_ALL;
                    search_idx <= skip_idx;  // 从skip_idx开始搜索
                    init_counter <= 0;
                    skip_counter <= 0;
                    init_done <= 0;
					switch_temp <= 0;
                end
                else if (module_add && enabled_count < main_pwr_num) begin
                    // 需要添加模块
                    state <= S_ADD_FIND;
                end else if (module_remove && enabled_count > 0) begin
                    // 需要删除模块
                    state <= S_REMOVE_DO;
                end
            end
            
            S_ADD_FIND: begin
                // 从当前search_idx开始，找到第一个健康的、未开启的模块
                if (search_idx >= 132) begin
                    search_idx <= 0;  // 循环到开头
                end
                
                if (pwr_map[search_idx] && !switch_temp[search_idx]) begin
                    // 找到可用的健康模块
                    state <= S_ADD_DO;
                end 
				else begin
                    // 继续搜索下一个
                    if (search_idx >= 132) begin
                        search_idx <= 0;
                    end else begin
                        search_idx <= search_idx + 1;
                    end
                    // 防止死循环：搜索了一圈都没找到
                    if (search_idx == 0) begin
                        state <= S_UPDATE_OUT;  // 没有可用模块
                    end
                end
            end
            
            S_ADD_DO: begin
                // 开启找到的模块
                switch_temp[search_idx] <= 1'b1;
                enabled_count <= enabled_count + 1;
                last_enabled_idx <= search_idx;
                
                // 下次从下一个开始搜索
                if (search_idx >= 132) begin
                    search_idx <= 0;
                end else begin
                    search_idx <= search_idx + 1;
                end
                state <= S_UPDATE_OUT;
            end
            
            S_REMOVE_DO: begin
                if (enabled_count > 0) begin
                    // 关闭最后一个开启的模块
                    switch_temp[last_enabled_idx] <= 1'b0;
                    enabled_count <= enabled_count - 1;
                    
                    if (enabled_count > 1) begin
                        // 需要查找前一个开启的模块
                        state <= S_FIND_LAST;
                        // 从上一个位置开始查找
                        search_idx <= (last_enabled_idx == 0) ? 131 : (last_enabled_idx - 1);
                    end else if (enabled_count == 1) begin
                        // 只剩一个模块，现在关闭了，所以没有开启的模块了
                        last_enabled_idx <= 0;
                        state <= S_UPDATE_OUT;
                    end else begin
                        // 没有开启的模块了
                        last_enabled_idx <= 0;
                        state <= S_UPDATE_OUT;
                    end
                end else begin
                    // 没有模块可删除
                    state <= S_UPDATE_OUT;
                end
            end
            
            S_FIND_LAST: begin
                if (search_idx == last_enabled_idx) begin
                    // 找了一圈，没找到其他开启的模块
                    // 这种情况理论上不会发生，因为enabled_count > 0
                    last_enabled_idx <= 0;
                    state <= S_UPDATE_OUT;
                end else if (switch_temp[search_idx]) begin
                    // 找到前一个开启的模块
                    last_enabled_idx <= search_idx;
                    state <= S_UPDATE_OUT;
                end else begin
                    // 继续向前查找
                    if (search_idx == 0) begin
                        search_idx <= 131;
                    end else begin
                        search_idx <= search_idx - 1;
                    end
                end
            end
            
            S_UPDATE_OUT: begin
                // 更新输出
                desired_switch_states <= switch_temp;
                switch_update_done <= 1'b1;
                state <= S_WAIT;  // 回到等待状态
            end
            
            default: state <= S_IDLE;
        endcase
    end
end

endmodule