`timescale 1ns/1ps
module tb_modes;
    import y044_pkg::*;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    reg [6:0] us=0;
    always @(posedge clk) us<=(us==99 ? 0 : us+1'b1);
    reg [1:0] mode=TRAIN;
    reg [13:0] width_ms=1;
    reg [31:0] period_us=10000,pulses=3;
    reg [7:0] cmd=0;
    reg ext_gate=0,reset_req=0;
    reg [31:0] inhibit=0;
    wire [2:0] state;
    wire [31:0] faults,pulse_count,rest_left,elapsed_us;
    wire [3:0] phase;
    wire engaged,running,qualified,reset_light,clear_inputs,stop_now,ext_start;
    pulse_engine #(.REST_US(5),.RESET_US(5),.SETTLE_US(5),.ARM_US(20)) dut(
        clk,rst_n,us==99,mode,width_ms,period_us,pulses,cmd,ext_gate,reset_req,
        inhibit,32'd0,32'd0,state,faults,pulse_count,rest_left,elapsed_us,phase,
        engaged,running,qualified,reset_light,clear_inputs,stop_now,ext_start);
    task automatic button(input [7:0] op);
        begin @(negedge clk); cmd=op; @(negedge clk); cmd=0; end
    endtask
    task automatic start;
        begin wait(rest_left==0); button(CMD_ARM); button(CMD_START); end
    endtask
    time start_t;
    integer k;
    initial begin #85000000; $fatal(1,"mode timeout"); end
    initial begin
        #70; rst_n=1;
        start();
        if(!running) $fatal(1,"train start");
        start_t=$time;
        for(k=0;k<3;k=k+1) begin
            if(k!=0) begin @(posedge running); @(negedge clk); end
            if($time-start_t!=k*10000000 || pulse_count!=k+1) $fatal(1,"100Hz period or count");
            @(negedge running); @(negedge clk);
            if($time-start_t!=k*10000000+1000000) $fatal(1,"1ms width");
        end
        if(engaged) $fatal(1,"three-shot train did not finish");
        start_t=$time;
        wait(rest_left==0);
        if($time-start_t<5000) $fatal(1,"rest truncated");
        pulses=0; period_us=12503; width_ms=3; start();
        start_t=$time;
        repeat(2) @(posedge running);
        @(negedge clk);
        if($time-start_t!=25006000 || pulse_count!=3) $fatal(1,"CW timing");
        button(CMD_STOP); if(engaged) $fatal(1,"CW stop");
        mode=EXTERNAL; width_ms=1; ext_gate=1;
        wait(rest_left==0); button(CMD_ARM); #23000;
        if(state!=ST_IDLE || running) $fatal(1,"arm timeout failed");
        ext_gate=0; button(CMD_ARM);
        #100; ext_gate=1;
        @(posedge running); start_t=$time;
        @(negedge running);
        if($time-start_t!=1000000 || state!=ST_FAULT || !faults[18]) $fatal(1,"external watchdog");
        ext_gate=0; reset_req=1; #20; reset_req=0; #12000;
        if(state!=ST_IDLE) $fatal(1,"recovery");
        mode=TRAIN; width_ms=1; period_us=10000; start();
        @(negedge running); #330; inhibit[11]=1;
        #20; inhibit=0; #12000000;
        if(running || state!=ST_FAULT || !faults[11] || pulse_count!=1) $fatal(1,"gap interlock failed");
        $display("PASS tb_modes finite 100Hz, CW 12503us, ARM timeout, stuck gate, fault in gap");
        $finish;
    end
endmodule
