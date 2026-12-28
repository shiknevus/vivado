`timescale 1ns/1ps
module tb_ramp;
    reg clk=0,rst_n=0,running=0;
    always #5 clk=~clk;
    reg [9:0] target,rise_us;
    wire [9:0] demand;
    wire plateau;
    linear_ramp dut(clk,rst_n,running,target,rise_us,target,demand,plateau);
    integer t,n,edges=0;
    reg [9:0] prev;
    time start_time;
    task automatic run_edge(input integer v, input integer us);
        begin
            @(negedge clk); running=0; target=v; rise_us=us;
            repeat(4) @(negedge clk);
            if(demand!==0 || plateau) $fatal(1,"reset");
            running=1; prev=0; start_time=$time;
            while(!plateau) begin
                @(negedge clk);
                if(demand<prev || demand>target || demand-prev>5 || $time-start_time>us*1000)
                    $fatal(1,"non-monotone or late edge");
                prev=demand;
            end
            if($time-start_time!=us*1000 || demand!==target) $fatal(1,"incorrect endpoint");
            edges=edges+1;
        end
    endtask
    initial begin
        #55; rst_n=1;
        for(t=50;t<=1000;t=t+10) run_edge(600,t);
        for(n=1;n<=600;n=n+1) run_edge(n,50);
        $display("PASS tb_ramp %0d edges, all 96 T1 values and 600 nonzero amplitudes",edges);
        $finish;
    end
endmodule
