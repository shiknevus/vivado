`timescale 1ns/1ps
// Short optical faults asynchronously preset a three-flop stretcher.
// Deassertion ripples through the chain. Two more registers synchronize the
// assertion before it reaches the synchronous sticky latch.
module trip_capture #(parameter W=4)
    (input wire clk,input wire rst_n,input wire [W-1:0] trip,
     input wire clear, output wire [W-1:0] latched);
    wire [W-1:0] caught,stable;
    reg [W-1:0] sticky;
    genvar i;
    generate for(i=0;i<W;i=i+1) begin : arm
        (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [2:0] stretch=3'b000;
        always @(posedge clk or posedge trip[i]) begin
            if(trip[i]) stretch<=3'b111;
            else stretch<={stretch[1:0],1'b0};
        end
        assign caught[i]=stretch[2];
        always @(posedge clk) begin
            if(!rst_n) sticky[i]<=0;
            else if(stable[i]) sticky[i]<=1;
            else if(clear) sticky[i]<=0;
        end
    end endgenerate
    levels_sync #(.W(W)) u_sync (
        .clk(clk), .rst_n(rst_n), .pins(caught), .levels(stable)
    );
    assign latched=sticky | stable;
endmodule
