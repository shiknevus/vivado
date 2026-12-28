`timescale 1ns / 1ps

module pwr_out_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
    input                               sync_flag                  ,
    input                               rotate_done                ,
    input              [ 131:0]         pwr_map                    ,// 健康模块映射
    input              [ 131:0]         rotate_switch_states       ,
    input                               ramp_busy                  ,
    input              [ 131:0]         ramp_switch_states         ,
    input              [ 131:0]         mode0_switch_states        ,//脉冲模式输出
    input              [   3:0]         mode_sel                   ,//0：手动加减模式  1：自动轮询模式  2：同步轮询方式
    input              [ 131:0]         ps_pwr_switch              ,//点动模式开启模块
    input              [  31:0]         target_vol                 ,

    output reg                          rotate_enable              ,
    output reg         [ 131:0]         pwr_switch                  
);


// reg                    [   2:0]         state                      ;
// reg                                     rotate_done_d0             ;
// wire                                    rotate_done_neg            ;
// reg                                     ramp_busy_d0               ;
// wire                                    ramp_busy_neg              ;
// assign rotate_done_neg = !rotate_done && rotate_done_d0;
// assign    ramp_busy_neg = !ramp_busy && ramp_busy_d0;

// // 下降沿检测
// always @(posedge clk_100m or negedge rst_n) begin
//     if (!rst_n) begin
//         rotate_done_d0 <= 0;
//         ramp_busy_d0 <= 0;
//     end
//     else begin
//         rotate_done_d0 <= rotate_done;
//         ramp_busy_d0 <= ramp_busy;
//     end
// end

// always @(posedge clk_100m or negedge rst_n) begin
//     if (!rst_n) begin
//         rotate_enable <= 0;
//     end
//     else if (!sync_flag || ramp_busy) begin
//         rotate_enable <= 0;
//     end
//     else if (sync_flag && ((target_vol < 800) || (target_vol >= 800 && ramp_busy_neg))) begin
//         rotate_enable <= 1;
//     end
// end

// // 一段式状态机
// always @(posedge clk_100m or negedge rst_n) begin
//     if (!rst_n) begin
//         pwr_switch <= 0;
//     end
//     else begin
//         if (sync_flag) begin
//             if ((mode_sel == 0 || mode_sel == 4)) begin
//                 pwr_switch <= mode0_switch_states;
//             end
//             else if (mode_sel == 1 || mode_sel == 2) begin
//                 // 模式1和2：轮询模式
//                 if (ramp_busy) begin
//                     pwr_switch <= ramp_switch_states;
//                 end
//                 else if (!ramp_busy && rotate_done_neg) begin
//                     pwr_switch <= rotate_switch_states;
//                 end
//                 // 其他情况保持原值
//             end
//             else if (mode_sel == 3) begin
//                 pwr_switch <= ps_pwr_switch;
//             end
//         end
//         else begin
//             // 非使能状态
//             pwr_switch <= 0;
//         end
//     end
// end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pwr_switch <= 0;
    end
    else begin
        if (sync_flag) begin
            if ((mode_sel == 0 || mode_sel == 4)) begin
                pwr_switch <= mode0_switch_states;
            end
            else if (mode_sel == 3) begin
                pwr_switch <= ps_pwr_switch;
            end
        end
        else begin
            // 非使能状态
            pwr_switch <= 0;
        end
    end
end


endmodule