`timescale 1ns / 1ps

module tb_linear_ctrl();

    // ---------- 时钟和复位 ----------
    reg         clk_100m;
    reg         rst_n;
    reg         enable;
    reg  [31:0] target_vol;
    reg  [31:0] feedback_vol;
    reg         feedback_valid;
    
    wire [31:0] ctrl_vol;
    wire        ctrl_valid;
    
    // ---------- 实例化被测模块 ----------
    linear_ctrl u_dut (
        .clk_100m       (clk_100m),
        .rst_n          (rst_n),
        .enable         (enable),
        .target_vol     (target_vol),
        .feedback_vol   (feedback_vol),
        .feedback_valid (feedback_valid),
        .ctrl_vol       (ctrl_vol),
        .ctrl_valid     (ctrl_valid)
    );
    
    // ---------- 时钟生成（100MHz，周期10ns） ----------
    always #5 clk_100m = ~clk_100m;
    
    // ---------- 任务：等待N个时钟周期 ----------
    task wait_clks(input integer n);
        repeat(n) @(posedge clk_100m);
    endtask
    
    // ---------- 主测试流程 ----------
    initial begin
        // ----- 1. 初始化 -----
        clk_100m = 0;
        rst_n = 0;
        enable = 0;
        target_vol = 32'd3000;
        feedback_vol = 32'd0;
        feedback_valid = 1'b0;
        
        wait_clks(10);
        rst_n = 1;
        wait_clks(5);
        
        // 【观察点1】enable=0，ctrl_vol 应该等于 target_vol（3000）
        
        // ----- 2. 使能，开始闭环 -----
        enable = 1;
        feedback_vol = 32'd0;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // 【观察点2】enable=1，ctrl_vol 从 3000 开始，以80步长逐步调整
        
        // ----- 3. 模拟反馈逐步上升 -----
        wait_clks(30);
        feedback_vol = 32'd2400;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(10);
        feedback_vol = 32'd2800;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(10);
        feedback_vol = 32'd2960;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 4. 目标突增 -----
        wait_clks(30);
        target_vol = 32'd8000;
        feedback_vol = 32'd2960;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // 模拟反馈逐步上升
        wait_clks(20);
        feedback_vol = 32'd4000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(20);
        feedback_vol = 32'd6000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(20);
        feedback_vol = 32'd7840;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 5. 目标突降 -----
        wait_clks(30);
        target_vol = 32'd2000;
        feedback_vol = 32'd7840;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // 模拟反馈逐步下降
        wait_clks(20);
        feedback_vol = 32'd6000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(20);
        feedback_vol = 32'd4000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(20);
        feedback_vol = 32'd2040;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 6. 反馈扰动（模拟干扰） -----
        wait_clks(30);
        target_vol = 32'd3000;
        feedback_vol = 32'd2040;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(20);
        feedback_vol = 32'd2800;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(10);
        feedback_vol = 32'd3050;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(10);
        feedback_vol = 32'd2960;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 7. 禁用使能（切回开环） -----
        wait_clks(30);
        enable = 0;
        target_vol = 32'd5000;
        
        // 【观察点3】enable=0，ctrl_vol 应该跳变到 target_vol（5000）
        wait_clks(20);
        
        // ----- 8. 重新使能 -----
        enable = 1;
        feedback_vol = 32'd2960;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // 【观察点4】enable=1，ctrl_vol 从 5000 开始调整
        
        // ----- 9. 极限测试：目标超出上限 -----
        wait_clks(30);
        enable = 0;
        target_vol = 32'd100000;
        wait_clks(10);
        // 【观察点5】enable=0，target_vol=100000 被限幅到 80000
        
        enable = 1;
        feedback_vol = 32'd2960;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(30);
        feedback_vol = 32'd80000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 10. 极限测试：目标为0 -----
        wait_clks(30);
        enable = 0;
        target_vol = 32'd0;
        wait_clks(10);
        // 【观察点6】enable=0，ctrl_vol 跳变到 0
        
        enable = 1;
        feedback_vol = 32'd80000;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        wait_clks(30);
        feedback_vol = 32'd0;
        feedback_valid = 1'b1;
        wait_clks(1);
        feedback_valid = 1'b0;
        
        // ----- 11. 结束仿真 -----
        wait_clks(50);
        $finish;
    end
    
    // ---------- 波形输出 ----------
    initial begin
        $dumpfile("tb_linear_ctrl.vcd");
        $dumpvars(0, tb_linear_ctrl);
    end

endmodule