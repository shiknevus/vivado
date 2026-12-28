`timescale 1ns/1ps
// Synchronous clock enable. Use tick as an enable, never as a derived clock.
// PERIOD >= 1. The first active edge with tick high is edge PERIOD after reset.
module tick_gen #(
    parameter integer PERIOD = 100
) (
    input wire clk, rst_n,
    output wire tick
);
    localparam integer WIDTH = PERIOD > 1 ? $clog2(PERIOD) : 1;
    reg [WIDTH-1:0] count;
    assign tick = rst_n && (count == PERIOD-1);
    always @(posedge clk) begin
        if (!rst_n || tick) count <= 0;
        else count <= count + 1'b1;
    end
endmodule
