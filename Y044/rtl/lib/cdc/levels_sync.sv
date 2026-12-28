`timescale 1ns/1ps
// Only for independent levels. Never use this block to transfer a data word.
module levels_sync #(parameter W=1, parameter [W-1:0] INIT=0)
    (input wire clk,input wire rst_n,input wire [W-1:0] pins,output wire [W-1:0] levels);
    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [W-1:0] meta, stable;
    always @(posedge clk) begin
        if(!rst_n) begin meta<=INIT; stable<=INIT; end
        else begin meta<=pins; stable<=meta; end
    end
    assign levels=stable;
endmodule
