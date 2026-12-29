`timescale 1ns/1ps
// One tick per clock models the slower mechanical timescale. No relay driving.
module tb_breakers;
    import y044_pkg::*;
    reg clk=0,rst_n=0,clear=0,heartbeat=1,safety_ok=1,power_fb=0,close_permit=1;
    always #5 clk=~clk;
    wire tick_us=1'b1;
    reg [4:0] h1=5'b10101,h2=5'b10101;
    reg [7:0] cmd=0;
    wire [3:0] permits,coils;
    wire [1:0] closed_ok,busy;
    wire [2:0] failed;
    wire power_on;
    cabinet #(.COIL_US(4),.FB_US(12)) dut(.*);
    integer checks=0,n;
    task automatic check(input logic ok, input string msg);
        begin checks=checks+1; if(ok!==1) $fatal(1,"%s busy=%b failed=%b coils=%b",msg,busy,failed,coils); end
    endtask
    task automatic pulse(input [7:0] op);
        begin cmd=op; @(negedge clk); cmd=0; #1; end
    endtask
    task automatic reset_fault;
        begin clear=1; @(negedge clk); clear=0; #1; check(!failed,"clear"); end
    endtask
    always @(negedge clk) if(rst_n && (coils[0] && coils[1] || coils[2] && coils[3]))
        $fatal(1,"coil conflict");
    initial begin
        repeat(3) @(negedge clk); rst_n=1; @(negedge clk);
        for(n=0;n<32;n=n+1) begin
            h1=n; h2=n; #1;
            check({permits[2],permits[0]}=={2{n==21}},"closure truth table");
            check({permits[3],permits[1]}=={2{n[0]}},"open truth table");
            check(closed_ok=={2{n==23}},"feedback truth table");
        end
        h1=21; h2=21;
        close_permit=0; pulse(CMD_CLOSE1); check(!coils && !busy,"unpermitted close");
        close_permit=1; pulse(CMD_CLOSE1); check(coils==1 && busy==1,"H1 close");
        pulse(CMD_CLOSE1); h1[1]=1;
        repeat(2) @(negedge clk); check(coils==1,"short closure pulse");
        @(negedge clk); check(!coils,"pulse was extended by duplicate command");
        @(negedge clk); check(!busy && !failed && closed_ok==1,"acknowledged closure");
        pulse(CMD_OPEN1); check(coils==2,"open");
        h1[1]=0; repeat(6) @(negedge clk); check(!busy && !failed,"open complete");
        pulse(CMD_CLOSE2); pulse(CMD_OPEN2);
        check(coils==8 && busy==2,"open failed to override closure");
        repeat(6) @(negedge clk); check(!failed && !busy,"H2 cancellation");
        pulse(CMD_CLOSE2); repeat(13) @(negedge clk);
        check(failed==2 && !busy && !coils && !permits[2],"no feedback timeout");
        pulse(CMD_CLOSE2); check(!coils,"automatic retry"); reset_fault();
        pulse(CMD_CLOSE1); h1[3]=1; #1;
        check(!coils,"earth switch did not remove close");
        @(negedge clk); h1[3]=0; check(failed==1,"earth switch not latched"); reset_fault();
        pulse(CMD_CLOSE1); pulse(CMD_STOP); check(!coils && failed==1,"STOP while closing"); reset_fault();
        pulse(CMD_CLOSE2); heartbeat=0; @(negedge clk); heartbeat=1;
        check(!coils && failed==2,"owner timeout while closing"); reset_fault();
        h2[1]=1; pulse(CMD_OPEN2); repeat(14) @(negedge clk);
        check(!coils && failed==2,"failed to open not detected");
        h2[1]=0; reset_fault();
        power_fb=1; pulse(CMD_ON); check(!power_on,"accepted pre-existing feedback");
        repeat(13) @(negedge clk); check(failed==4,"stuck feedback not detected");
        clear=1; @(negedge clk); clear=0; check(failed==4,"welded feedback cleared");
        power_fb=0; reset_fault();
        pulse(CMD_ON); check(power_on,"power on");
        repeat(14) @(negedge clk); check(!power_on && failed==4,"pickup timeout"); reset_fault();
        pulse(CMD_ON); power_fb=1; repeat(15) @(negedge clk);
        check(power_on && !failed,"steady power"); power_fb=0;
        @(negedge clk); check(!power_on && failed==4,"running feedback dropout"); reset_fault();
        pulse(CMD_ON); power_fb=1; repeat(3) @(negedge clk); safety_ok=0;
        @(negedge clk); check(!power_on,"safety chain");
        power_fb=0; safety_ok=1; repeat(15) @(negedge clk);
        check(!power_on && !failed,"spontaneous restart");
        $display("PASS tb_breakers %0d checks, full H1/H2 contact tables, override, timeouts, power faults",checks);
        $finish;
    end
    initial begin #30000; $fatal(1,"timeout"); end
endmodule
