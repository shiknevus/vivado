`timescale 1ns/1ps
// RTL phase sweep only. Minimum physical pulse width depends on the receiver,
// wiring, FPGA speed grade and IO implementation.
module tb_protection;
    reg clk=0,rst_n=0,clear=0;
    reg [5:0] trip=0;
    wire [5:0] latched;
    trip_capture #(.W(6)) dut(.*);
    always #5 clk=~clk;
    integer n,k,checks=0;
    realtime start_t,worst=0;
    initial begin
        repeat(6) @(negedge clk); rst_n=1;
        for(n=0;n<6;n=n+1) for(k=0;k<20;k=k+1) begin
            @(negedge clk); #(0.173+0.5*k);
            start_t=$realtime; trip[n]=1; #1.5; trip[n]=0;
            wait(latched[n]); #0.001;
            if(latched!==(6'b1<<n)) $fatal(1,"cross-trigger");
            if($realtime-start_t>worst) worst=$realtime-start_t;
            if($realtime-start_t>20.01) $fatal(1,"capture late");
            repeat(8) @(negedge clk);
            if(latched!==(6'b1<<n)) $fatal(1,"short pulse not held");
            clear=1; @(negedge clk); clear=0;
            if(latched!==0) $fatal(1,"clear failed");
            checks=checks+1;
        end
        trip='1; clear=1; repeat(10) @(negedge clk);
        if(!(&latched)) $fatal(1,"persistent fault cleared");
        clear=0; trip=0; repeat(20) @(negedge clk);
        if(!(&latched)) $fatal(1,"reset edge deassertion");
        $display("PASS tb_protection %0d phase/channel cases at 1.5ns RTL input, max capture %.3f ns, persistent trip priority",checks,worst);
        $finish;
    end
    initial begin #30000; $fatal(1,"timeout"); end
endmodule
