`timescale 1ns/1ps
module tb_trace;
    reg clk=0,rst_n=0,arm=0,freeze=0,sample=0;
    reg [15:0] v_q=0,i_q=0;
    reg [8:0] read_index=0;
    wire [31:0] info,rd;
    trace_recorder dut(.*);
    always #5 clk=~clk;
    integer k,a;
    initial begin
        repeat(4) @(negedge clk); rst_n=1; @(negedge clk);
        if(info!==32'h80000000) $fatal(1,"trace initial state");
        arm=1; @(negedge clk); arm=0; sample=1;
        for(k=0;k<1301;k=k+1) begin
            v_q=k; i_q=~k; @(negedge clk);
        end
        freeze=1; v_q=0; i_q=0; @(negedge clk); freeze=0;
        if(info[31]!==1 || info[25:16]!==512 || info[8:0]!==277) $fatal(1,"ring head or count");
        for(k=789;k<1301;k=k+1) begin
            a=info[8:0]+k-789; read_index=a; @(negedge clk);
            if(rd!=={k[15:0],~k[15:0]}) $fatal(1,"ring order %d",k);
        end
        arm=1; @(negedge clk); arm=0;
        if(info!==0) $fatal(1,"trace arm");
        repeat(3) @(negedge clk);
        if(info!==32'h00030003) $fatal(1,"trace prefix");
        $display("PASS tb_trace 1301 samples, two wraps, 512 frozen words in time order, rearm");
        $finish;
    end
    initial begin #30000; $fatal(1,"timeout"); end
endmodule
