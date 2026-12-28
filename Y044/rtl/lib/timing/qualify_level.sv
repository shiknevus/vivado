`timescale 1ns/1ps
// Input is synchronous. A false level clears on the next clock, even between
// ticks. TICKS >= 1. Use the input itself for immediate interlock withdrawal.
module qualify_level #(
    parameter integer TICKS = 10000
) (
    input wire clk, rst_n, tick, level,
    output wire qualified
);
    localparam integer WIDTH = TICKS > 1 ? $clog2(TICKS+1) : 1;
    reg [WIDTH-1:0] count;
    assign qualified = count >= TICKS;
    always @(posedge clk) begin
        if (!rst_n || !level) count <= 0;
        else if (tick && !qualified) count <= count + 1'b1;
    end
endmodule
