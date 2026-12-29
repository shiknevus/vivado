`timescale 1ns / 1ps

module moving_average_tb;

    reg         clk_100m;
    reg         rst_n;

    reg  [7:0]  window_size_cfg;
    reg         window_size_cfg_valid;

    reg  [15:0] adc_value_ch0;
    reg         adc_value_ch0_valid;
    reg  [15:0] adc_value_ch1;
    reg         adc_value_ch1_valid;

    wire [15:0] adc_aver_ch0;
    wire        adc_aver_ch0_valid;
    wire [15:0] adc_aver_ch1;
    wire        adc_aver_ch1_valid;

    integer csv_file;
    integer k;

    moving_average u_moving_average (
        .clk_100m              (clk_100m),
        .rst_n                 (rst_n),

        .window_size_cfg       (window_size_cfg),
        .window_size_cfg_valid (window_size_cfg_valid),

        .adc_value_ch0         (adc_value_ch0),
        .adc_value_ch0_valid   (adc_value_ch0_valid),
        .adc_value_ch1         (adc_value_ch1),
        .adc_value_ch1_valid   (adc_value_ch1_valid),

        .adc_aver_ch0          (adc_aver_ch0),
        .adc_aver_ch0_valid    (adc_aver_ch0_valid),
        .adc_aver_ch1          (adc_aver_ch1),
        .adc_aver_ch1_valid    (adc_aver_ch1_valid)
    );

    // 100 MHz clock
    always #5 clk_100m = ~clk_100m;

    // 记录 CSV。$time 在当前 timescale 下按 ps 记录。
    always @(posedge clk_100m) begin
        #1;
        $fwrite(csv_file, "%0t,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d\n",
                $time,
                rst_n,
                window_size_cfg,
                window_size_cfg_valid,
                adc_value_ch0,
                adc_value_ch0_valid,
                adc_aver_ch0,
                adc_aver_ch0_valid,
                adc_value_ch1,
                adc_value_ch1_valid,
                adc_aver_ch1,
                adc_aver_ch1_valid);
    end

    task idle_cycles;
        input integer cycle_num;
        integer m;
        begin
            for (m = 0; m < cycle_num; m = m + 1)
                @(negedge clk_100m);
        end
    endtask

    task set_window_size;
        input [7:0] size;
        begin
            @(negedge clk_100m);
            window_size_cfg       = size;
            window_size_cfg_valid = 1'b1;

            @(negedge clk_100m);
            window_size_cfg_valid = 1'b0;
        end
    endtask

    task send_ch0_sample;
        input [15:0] sample;
        begin
            @(negedge clk_100m);
            adc_value_ch0       = sample;
            adc_value_ch0_valid = 1'b1;

            @(negedge clk_100m);
            adc_value_ch0_valid = 1'b0;
        end
    endtask

    task send_ch1_sample;
        input [15:0] sample;
        begin
            @(negedge clk_100m);
            adc_value_ch1       = sample;
            adc_value_ch1_valid = 1'b1;

            @(negedge clk_100m);
            adc_value_ch1_valid = 1'b0;
        end
    endtask

    task send_both_sample;
        input [15:0] sample_ch0;
        input [15:0] sample_ch1;
        begin
            @(negedge clk_100m);

            adc_value_ch0       = sample_ch0;
            adc_value_ch0_valid = 1'b1;

            adc_value_ch1       = sample_ch1;
            adc_value_ch1_valid = 1'b1;

            @(negedge clk_100m);

            adc_value_ch0_valid = 1'b0;
            adc_value_ch1_valid = 1'b0;
        end
    endtask

    initial begin
        clk_100m              = 1'b0;
        rst_n                 = 1'b0;

        window_size_cfg       = 8'd4;
        window_size_cfg_valid = 1'b0;

        adc_value_ch0         = 16'd0;
        adc_value_ch0_valid   = 1'b0;
        adc_value_ch1         = 16'd0;
        adc_value_ch1_valid   = 1'b0;

        csv_file = $fopen("moving_average_result.csv", "w");

        $fwrite(csv_file, "time_ps,rst_n,window_size_cfg,window_size_cfg_valid,ch0_input,ch0_input_valid,ch0_average,ch0_average_valid,ch1_input,ch1_input_valid,ch1_average,ch1_average_valid\n");

        // 可选：生成 VCD 波形文件
        $dumpfile("moving_average_tb.vcd");
        $dumpvars(0, moving_average_tb);

        // 复位
        repeat (5) @(negedge clk_100m);
        rst_n = 1'b1;
        idle_cycles(2);

        //==============================================================
        // 测试 1：窗口 1
        // 输出应等于当前输入
        //==============================================================
        set_window_size(8'd1);

        send_both_sample(16'd100,  16'd1000);
        send_both_sample(16'd200,  16'd1200);
        send_both_sample(16'd300,  16'd1400);

        idle_cycles(3);

        //==============================================================
        // 测试 2：窗口 2
        // ch0: 100,200 -> 150
        // ch1: 1000,1200 -> 1100
        //==============================================================
        set_window_size(8'd2);

        send_both_sample(16'd100,  16'd1000);
        send_both_sample(16'd200,  16'd1200);
        send_both_sample(16'd300,  16'd1400);

        idle_cycles(3);

        //==============================================================
        // 测试 3：窗口 4，并插入空闲周期
        // ch0: 100,200,300,400 -> 250
        // ch1: 1000,1200,1400,1600 -> 1300
        //==============================================================
        set_window_size(8'd4);

        send_ch0_sample(16'd100);
        idle_cycles(1);
        send_ch0_sample(16'd200);
        send_ch0_sample(16'd300);
        idle_cycles(2);
        send_ch0_sample(16'd400);
        send_ch0_sample(16'd500);

        send_ch1_sample(16'd1000);
        send_ch1_sample(16'd1200);
        idle_cycles(1);
        send_ch1_sample(16'd1400);
        send_ch1_sample(16'd1600);
        send_ch1_sample(16'd1800);

        idle_cycles(3);

        //==============================================================
        // 测试 4：窗口 8
        // ch0: 800~1500 -> 1150
        // ch1: 2000~2700 -> 2350
        //==============================================================
        set_window_size(8'd8);

        for (k = 0; k < 8; k = k + 1) begin
            send_both_sample(16'd800  + k * 16'd100,
                             16'd2000 + k * 16'd100);
        end

        // 滑动后：
        // ch0: 900~1600 -> 1250
        // ch1: 2100~2800 -> 2450
        send_both_sample(16'd1600, 16'd2800);

        idle_cycles(3);

        //==============================================================
        // 测试 5：非法窗口 3
        // 新版 DUT 应恢复为默认窗口 4
        //==============================================================
        set_window_size(8'd3);

        send_both_sample(16'd100, 16'd1000);
        send_both_sample(16'd200, 16'd1100);
        send_both_sample(16'd300, 16'd1200);
        send_both_sample(16'd400, 16'd1300);

        idle_cycles(3);

        //==============================================================
        // 测试 6：最大窗口 64
        // 65 是非法值，应恢复为默认窗口 4
        //==============================================================
        set_window_size(8'd65);

        send_both_sample(16'd500, 16'd1500);
        send_both_sample(16'd600, 16'd1600);
        send_both_sample(16'd700, 16'd1700);
        send_both_sample(16'd800, 16'd1800);

        idle_cycles(5);

        //==============================================================
        // 测试 7：窗口 64
        // ch0: 100~163，共 64 点，平均值为 131
        // ch1: 1000~1063，共 64 点，平均值为 1031
        //==============================================================
        set_window_size(8'd64);

        for (k = 0; k < 64; k = k + 1) begin
            send_both_sample(16'd1000 + k,
                             16'd2000 + k);
        end

        // 新窗口：
        // ch0: 1001~1064，平均值为 1032
        // ch1: 2001~2064，平均值为 2032
        send_both_sample(16'd1064, 16'd2064);

        idle_cycles(5);

        $fclose(csv_file);
        $finish;
    end

endmodule