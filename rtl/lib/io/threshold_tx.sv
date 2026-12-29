`timescale 1ns/1ps
// Fractional frequency output. Average Hz = clk_Hz * setting / (DIVISOR * FS).
// Use DIVISOR >= 2, FS >= 1. Zero, disabled and out-of-range inputs go dark.
module threshold_tx #(parameter integer FS=750, WIDTH=10, DIVISOR=50) (
    input wire clk, input wire rst_n, enable,
    input wire [WIDTH-1:0] setting, output reg light
);
    localparam integer W=$clog2(DIVISOR*FS);
    localparam [W:0] LIMIT=DIVISOR*FS;
    reg [W-1:0] phase;
    wire [W:0] next_phase={1'b0,phase}+setting;
    always @(posedge clk) begin
        if(!rst_n || !enable || setting==0 || setting>FS) begin
            phase<=0; light<=0;
        end else begin
            phase<=(next_phase>=LIMIT) ? next_phase-LIMIT : next_phase;
            light<=(phase<LIMIT/2);
        end
    end
endmodule
