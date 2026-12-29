`timescale 1ns/1ps
// Asynchronous assertion, local clock release.
module reset_sync(input wire clk, input wire arst_n, output wire rst_n);
    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [2:0] pipe;
    always @(posedge clk or negedge arst_n)
        if(!arst_n) pipe<=0;
        else pipe<={pipe[1:0],1'b1};
    assign rst_n=pipe[2];
endmodule