`timescale 1ns/1ps
// Quarantine is sticky across pulses, including recovery of the light.
// Before the one-second qualification, a witnessed light -> dark transition
// is actionable. On a selected loss, exclude also all currently dark spares.
// A link error is a separate global trip.
module psm_monitor (
    input wire clk,rst_n,clear,running,qualified,fresh,
    input wire [167:0] loss,selected,offline,
    input wire [9:0] target,
    output reg [167:0] quarantine,
    output wire [167:0] blocked,
    output reg [31:0] changes,
    output reg [7:0] available_kv,
    output reg [2:0] available_fine,
    output reg feasible
);
    import psm_pkg::*;
    reg [167:0] proved;
    wire replace_now = |(loss & proved & selected & ~offline & ~quarantine);
    wire [167:0] suspect = loss & ({168{qualified}} | proved | ({168{replace_now}} & ~selected));
    wire [167:0] new_bad = suspect & ~quarantine & ~offline;
    assign blocked=offline | quarantine;
    always @(posedge clk) begin
        if(!rst_n || clear) begin quarantine<=0; proved<=0; changes<=0; end
        else if(!running) proved<=0;
        else if(fresh) begin
            proved<=proved | ~loss;
            quarantine<=quarantine | new_bad;
            if(|(new_bad & selected)) changes<=changes+1'b1;
        end
    end
    wire [159:0] good;
    wire [3:0] fine,half;
    reg [4:0] pop[0:9];
    reg [7:0] first,second;
    reg [2:0] fine_d,half_d,fine_q,half_q;
    genvar i;
    generate
        for(i=0;i<160;i=i+1) begin : c
            assign good[i]=!blocked[coarse_index(i)];
        end
        for(i=0;i<4;i=i+1) begin : s
            assign fine[i]=!blocked[fine_index(i)];
            assign half[i]=!blocked[half_index(i)];
        end
        for(i=0;i<10;i=i+1) begin : blocks
            always @(posedge clk) pop[i]<=pop16(good[16*i+:16]);
        end
    endgenerate
    wire [17:0] scaled=target*8'd205;
    wire [7:0] kilo=scaled[17:10];
    wire [9:0] residue=target-kilo*3'd5;
    always @(posedge clk) begin
        first<=pop[0]+pop[1]+pop[2]+pop[3]+pop[4];
        second<=pop[5]+pop[6]+pop[7]+pop[8]+pop[9];
        fine_d<=pop4(fine); half_d<=pop4(half);
        fine_q<=fine_d; half_q<=half_d;
        available_kv<=first+second+half_q[2:1];
        available_fine<=fine_q;
        feasible<=rst_n && target<=600 && (kilo<=available_kv) && (residue<=available_fine);
    end
endmodule
