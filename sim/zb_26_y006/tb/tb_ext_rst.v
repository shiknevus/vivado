`timescale 1ns/1ps

module tb_ext_rst;

    reg  clk_100m;
    reg  rst_n;
    reg  i_fault_rst;
    reg  i_total_fault;
    reg  fault_clr_cmd;
    wire ext_fault_rst;

    ext_rst dut (
        .clk_100m      (clk_100m),
        .rst_n         (rst_n),
        .i_fault_rst   (i_fault_rst),
        .i_total_fault (i_total_fault),
        .fault_clr_cmd (fault_clr_cmd),
        .ext_fault_rst (ext_fault_rst)
    );

    // 100 MHz clock, 10 ns period
    initial begin
        clk_100m = 1'b0;
        forever #5 clk_100m = ~clk_100m;
    end

    initial begin
        rst_n         = 1'b0;
        i_fault_rst   = 1'b1;
        i_total_fault = 1'b0;  // 初始有故障
        fault_clr_cmd = 1'b0;

        #100;
        rst_n = 1'b1;
        #100;

        // 第一次外部复位：i_fault_rst低3ms
        i_fault_rst = 1'b0;
        #3_000_100;
        if (ext_fault_rst !== 1'b1)
            $fatal(1, "FAIL: 第一次3ms外部复位没有触发");
        $display("PASS 1: 第一次外部复位触发");

        // 复位期间故障清除
        i_fault_rst   = 1'b1;
        i_total_fault = 1'b1;
        #2_000_100;
        if (ext_fault_rst !== 1'b0)
            $fatal(1, "FAIL: 2ms复位脉冲没有结束");
        $display("PASS 2: 第一次2ms复位结束");

        // 复位结束后0.5ms，在1ms保护窗口内再次产生故障
        #500_000;
        i_total_fault = 1'b0;
        #100;
        if (ext_fault_rst !== 1'b0)
            $fatal(1, "FAIL: 保护窗口内故障后输出应保持低");
        $display("PASS 3: 1ms保护窗口内再次故障，进入锁定");

        // 锁定后再次产生外部复位请求，应该被忽略
        i_fault_rst = 1'b0;
        #3_000_100;
        if (ext_fault_rst !== 1'b0)
            $fatal(1, "FAIL: 锁定后不应再接收外部复位");
        $display("PASS 4: 锁定后忽略i_fault_rst外部复位请求");

        // 结束时保持正常输入状态
        i_fault_rst   = 1'b1;
        i_total_fault = 1'b1;
        fault_clr_cmd = 1'b0;
        #1_000_000;

        if (ext_fault_rst !== 1'b0)
            $fatal(1, "FAIL: 锁定测试结束时ext_fault_rst不应为高");

        $display("TEST PASSED");
        $finish;
    end

endmodule
