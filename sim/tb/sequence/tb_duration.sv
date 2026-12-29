`timescale 1ns/1ps
// Optional long ModelSim test. Full production billion-cycle width test with
// 100 MHz clock. Compress only inter-shot idle time by applying one logical
// microsecond tick each idle clock. No DUT counters are forced or shortened.
module tb_duration;
    import y044_pkg::*;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    reg [7:0] cmd=0;
    wire [2:0] state;
    wire [31:0] faults,pulse_count,rest_left,elapsed_us;
    wire [3:0] phase;
    wire engaged,running,qualified,reset_light,clear_inputs,stop_now,ext_start;
    time start_time;
    pulse_engine dut(clk,rst_n,!running,2'd0,14'd10000,32'd0,32'd1,cmd,1'b0,1'b0,
        32'd0,32'd0,32'd0,state,faults,pulse_count,rest_left,elapsed_us,phase,
        engaged,running,qualified,reset_light,clear_inputs,stop_now,ext_start);
    initial begin
        repeat(5) @(negedge clk); rst_n=1;
        start_time=$time;
        @(negedge clk);
        if(rest_left!=299999999) $fatal(1,"wrong production boot rest");
        wait(rest_left==1);
        @(negedge clk); cmd=CMD_ARM; @(negedge clk);
        if(state!=ST_IDLE || $time-start_time!=64'd3000000000) $fatal(1,"boot inhibit");
        @(negedge clk); cmd=CMD_START;
        @(negedge clk); cmd=0; start_time=$time;
        if(!running) $fatal(1,"did not start");
        @(posedge qualified); @(negedge clk);
        if($time-start_time!=64'd1000000000) $fatal(1,"1 s feedback guard");
        @(negedge running); @(negedge clk);
        if($time-start_time!=64'd10000000000 || faults!=0 || pulse_count!=1)
            $fatal(1,"10 s width");
        if(rest_left<300000000 || rest_left>300000001) $fatal(1,"rest after shot");
        $display("PASS tb_duration 300000000 boot microticks, 1s guard, 10s at 100 MHz, full counter widths");
        $finish;
    end
    initial begin #(64'd16000000000); $fatal(1,"duration timeout"); end
endmodule
