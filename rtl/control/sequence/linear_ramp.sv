`timescale 1ns/1ps
// DDA generates exactly N increments in rise_us*100 control clocks. Only
// whole 1 kV additions during most of the edge, then the necessary 200 V
// residues. This avoids toggling four small cells on every coarse increment.
module linear_ramp(
    input wire clk,rst_n,running,
    input wire [9:0] target,rise_us,regulated,
    output wire [9:0] demand,output reg plateau
);
    reg [16:0] span;
    reg [17:0] accumulator;
    reg [9:0] ramp,command,whole_target;
    reg [2:0] fifth;
    wire [17:0] next_sum=accumulator+target;
    wire [17:0] scale=target*8'd205;
    always @(posedge clk) begin
        span<=rise_us*7'd100;
        whole_target<=scale[17:10]*3'd5;
        if(!rst_n || !running || target==0) begin
            accumulator<=0; ramp<=0; command<=0; fifth<=0; plateau<=0;
        end else if(!plateau) begin
            if(next_sum>=span) begin
                accumulator<=next_sum-span;
                ramp<=ramp+1'b1;
                fifth<=(fifth==4) ? 0 : fifth+1'b1;
                if(fifth==4 || ramp>=whole_target) command<=ramp+1'b1;
                if(ramp+1'b1==target) plateau<=1;
            end else accumulator<=next_sum;
        end
    end
    assign demand=running ? (plateau ? regulated : command) : 0;
endmodule
