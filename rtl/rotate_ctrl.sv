//仿真通过	2025.11.25	luhaiyang
`timescale 1ns / 1ps

module rotate_ctrl (
    input                               clk_100m                   ,
    input                               rst_n                      ,
	input								sync_flag	,
	input			[3:0]				mode_sel	,
    input                               cycle_end                  ,
    input                               rotate_enable              ,
    input              [  131:0]         pwr_map                    ,
    input              [  15:0]         main_pwr_num               ,
    input              [   7:0]         current_target_modules     ,

    output reg         [   7:0]         skip_idx                   ,
    output reg                          rotate_done                ,
    output reg         [  131:0]         rotate_switch_states        
);


reg                    [   3:0]         state                      ;
reg                    [   7:0]         idx                        ;
reg                    [   7:0]         sel_cnt                    ;
reg                    [  131:0]         switch_temp                ;
reg                    [   7:0]         find_idx                   ;
reg                                     second_round               ;
reg                    [   7:0]         last_target_modules        ;
reg                    [  131:0]         lase_pwr_map               ;
reg                    [  15:0]         main_pwr_num_r             ;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        main_pwr_num_r <= 0;
    end
    else begin
        main_pwr_num_r <= main_pwr_num;
    end
end


// 状态定义（修改）
localparam S_IDLE   = 4'd0;  // 空闲/保持状态
localparam S_FIND   = 4'd1;  // 轮询查找状态
localparam S_SELECT = 4'd2;  // 正常轮询选择状态
localparam S_RECALC = 4'd3;  // 条件变化重新计算状态
localparam S_DONE   = 4'd4;  // 完成状态

// 1段式状态机（修改部分）
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state <= S_IDLE;
        skip_idx <= 0;
        find_idx <= 0;
        idx <= 0;
        sel_cnt <= 0;
        switch_temp <= {132{1'b0}};
        rotate_switch_states <= {132{1'b0}};
        second_round <= 0;
        last_target_modules <= 0;
        lase_pwr_map <= 0;
        rotate_done <= 0;
    end else if (rotate_enable && sync_flag && (mode_sel == 1 || mode_sel == 2)) begin
        case (state)
            S_IDLE: begin
                second_round <= 0;
                rotate_done <= 0;
                
                if (cycle_end) begin
                    // 触发新一轮轮询查找
                    state <= S_FIND;
                    sel_cnt <= 0;
                    switch_temp <= 0;
                    find_idx <= skip_idx;
                end
                else if ((last_target_modules != current_target_modules) || (lase_pwr_map != pwr_map)) begin
                    // 条件变化，进入重新计算状态
                    state <= S_RECALC;
                    sel_cnt <= 0;
                    switch_temp <= 0;
                    idx <= skip_idx;  // 从当前skip_idx位置开始，不影响轮询顺序
                end
            end
            
            S_FIND: begin
                // 原有FIND状态逻辑不变
                if (find_idx > main_pwr_num_r - 1) begin
                    if (pwr_map == 0) begin
                        state <= S_IDLE;
                    end else begin
                        find_idx <= 0;
                    end
                end else if (pwr_map[find_idx]) begin
                    state <= S_SELECT;
                    if (find_idx == main_pwr_num_r - 1) begin
                        idx <= 0;
                        skip_idx <= 0;
                    end else begin
                        idx <= find_idx + 1;
                        skip_idx <= find_idx + 1;
                    end
                    sel_cnt <= 0;
                    switch_temp <= 0;
                    second_round <= 0;
                end else begin
                    find_idx <= find_idx + 1;
                end
            end
            
            S_SELECT: begin
                // 正常轮询的选择逻辑
                if (idx >= main_pwr_num_r) begin
                    if (sel_cnt >= current_target_modules || second_round) begin
                        state <= S_DONE;
                        idx <= 0;
                    end else begin
                        idx <= 0;
                        second_round <= 1;
                    end
                end else if (pwr_map[idx] && sel_cnt < current_target_modules) begin
                    switch_temp[idx] <= 1'b1;
                    sel_cnt <= sel_cnt + 1;
                    idx <= idx + 1;
                end else begin
                    idx <= idx + 1;
                end
            end
            
            S_RECALC: begin
                // 条件变化重新计算，逻辑类似S_SELECT但不影响skip_idx
                if (idx >= main_pwr_num_r) begin
                    if (sel_cnt >= current_target_modules || second_round) begin
                        state <= S_DONE;
                        idx <= 0;
                    end else begin
                        idx <= 0;
                        second_round <= 1;
                    end
                end else if (pwr_map[idx] && sel_cnt < current_target_modules) begin
                    switch_temp[idx] <= 1'b1;
                    sel_cnt <= sel_cnt + 1;
                    idx <= idx + 1;
                end else begin
                    idx <= idx + 1;
                end
            end
            
            S_DONE: begin
                rotate_switch_states <= switch_temp;
                last_target_modules <= current_target_modules;
                lase_pwr_map <= pwr_map;
                rotate_done <= 1;
                state <= S_IDLE;
            end
            
            default: begin
                state <= S_IDLE;
            end
        endcase
    end
    else begin
        state <= S_IDLE;
    end
end

endmodule