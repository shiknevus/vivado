`timescale 1ns/1ps
// Single-cycle synchronous read, like the RAM port of an AXI BRAM controller.
// ARM never consumes a shadow value. Full-word writes only, one-shot commands.
module control_regs #(
    parameter integer WATCHDOG_US=250000
) (
    input wire clk, rst_n, tick_us, remote,
    input wire en, input wire [3:0] we, input wire [11:0] addr,
    input wire [31:0] wdata, output reg [31:0] rdata,
    input wire [31:0] status, faults,
    input wire [2047:0] telemetry,
    input wire idle, input wire permit_cmd,
    output wire [7:0] opcode, output wire execute,
    output reg configured, output y044_pkg::config_t cfg,
    output wire heartbeat, output wire dirty,
    output wire [15:0] invalid
);
    import y044_pkg::*;
    reg [31:0] shadow[0:19];
    reg [19:0] written;
    reg [31:0] last_cmd;
    reg [15:0] rejected;
    reg changed;
    reg [15:0] token;
    reg owner;
    reg [31:0] life;
    wire full_write=en && (&we) && (addr[1:0]==0);
    wire cmd_write=full_write && addr==12'h010;
    wire keyed=cmd_write && (wdata[31:8]==24'h594400);
    wire cfg_addr=addr>=12'h020 && addr<=12'h06c;
    wire [4:0] index=addr[6:2]-5'd8;
    wire token_write=full_write && addr==12'h014 && wdata[31:17]==15'h5220
                     && wdata[16]==remote;
    assign heartbeat=(life!=0 && owner==remote);
    assign dirty=changed;
    assign opcode=keyed ? wdata[7:0] : 8'd0;
    wire stop_cmd=opcode==CMD_STOP || opcode==CMD_OFF ||
                  opcode==CMD_OPEN1 || opcode==CMD_OPEN2;
    assign execute=keyed && permit_cmd &&
                   (heartbeat || stop_cmd || opcode==CMD_SNAPSHOT || opcode==CMD_CLEAR) &&
                   (opcode!=CMD_COMMIT || (invalid==0 && idle));

    // Validate the original 32-bit values BEFORE any narrowing conversion.
    // Capture the width-derived limit on the same edge as shadow[3]. This
    // keeps the multiplier off the command/interlock path with no extra cycle
    // between a final recipe write and COMMIT. Both use full 32-bit arithmetic.
    reg [31:0] min_period;
    assign invalid[0]=shadow[0]>2;
    assign invalid[1]=shadow[1]>600;
    assign invalid[2]=shadow[2]<50 || shadow[2]>1000 || (shadow[2][9:0]%10)!=0;
    // Width includes the rising edge. Leave at least one 10 us time step
    // after T1. Zero width is the explicitly disabled setting.
    assign invalid[3]=shadow[3]>10000 || (shadow[3]==1 && shadow[2]>=1000);
    assign invalid[4]=(shadow[0]==TRAIN) ? (shadow[4]<10000 || shadow[4]<min_period)
                                         : (shadow[4]!=0 || shadow[5]!=1);
    assign invalid[5]=shadow[6]>750 || shadow[6]<=shadow[1];
    assign invalid[6]=shadow[7]>300;
    assign invalid[7]=shadow[8]<1 || shadow[8]>10;
    assign invalid[8]=shadow[9]<10 || shadow[9]>50;
    assign invalid[9]=shadow[10]>15 || shadow[10]*20>shadow[1];
    assign invalid[10]=|(shadow[11]&32'hc000c000);
    assign invalid[11]=shadow[12]<16384 || shadow[12]>262143;
    assign invalid[12]=shadow[13]<16384 || shadow[13]>262143;
    assign invalid[13]=|shadow[19][31:8];
    assign invalid[14]=!(&written);
    assign invalid[15]=1'b0;
    config_t candidate;
    always @* begin
        candidate.mode=shadow[0][1:0]; candidate.steps=shadow[1][9:0];
        candidate.rise_us=shadow[2][9:0]; candidate.width_ms=shadow[3][13:0];
        candidate.period_us=shadow[4]; candidate.pulses=shadow[5];
        candidate.ov_steps=shadow[6][9:0]; candidate.oc_amps=shadow[7][8:0];
        candidate.uv_pct=shadow[8][3:0]; candidate.arc_us=shadow[9][5:0];
        candidate.trim_steps=shadow[10][3:0];
        candidate.v_zero=shadow[11][13:0]; candidate.i_zero=shadow[11][29:16];
        candidate.v_gain=shadow[12][17:0]; candidate.i_gain=shadow[13][17:0];
        candidate.offline={shadow[19][7:0],shadow[18],shadow[17],shadow[16],shadow[15],shadow[14]};
    end
    integer k;
    always @(posedge clk) begin
        if(!rst_n) begin
            life<=0; owner<=0; token<=0; configured<=0; cfg<='0;
            written<=0; changed<=1; rejected<=0; last_cmd<=0;
            min_period<=32'd500;
            for(k=0;k<20;k=k+1) shadow[k]<=0;
        end else begin
            if(owner!=remote) life<=0;
            else if(tick_us && life!=0) life<=life-1'b1;
            if(token_write && (!heartbeat || wdata[15:0]==(token+16'd1))) begin
                owner<=remote;
                token<=wdata[15:0];
                life<=WATCHDOG_US;
            end
            // Never carry an unfinished recipe or the right to ARM across
            // a lease expiry or a change of operator. Active readback and
            // the fault recorder survive until the next explicit commit.
            if(!heartbeat) begin written<=0; changed<=1; end
            else if(full_write && cfg_addr && idle) begin
                shadow[index]<=wdata;
                if(index==3) min_period<=wdata*32'd1000+32'd500;
                written[index]<=1;
                changed<=1;
            end
            if(execute && opcode==CMD_COMMIT) begin
                cfg<=candidate;
                configured<=1;
                changed<=0;
            end
            if(en && |we && addr==12'h010)
                last_cmd<={last_cmd[31:16]+16'd1,7'd0,execute,wdata[7:0]};
            if(en && |we && !(execute || (full_write && cfg_addr && idle && heartbeat) ||
                (token_write && (!heartbeat || wdata[15:0]==(token+16'd1)))))
                rejected<=rejected+1'b1;
        end
    end
    always @(posedge clk) begin
        if(!rst_n) rdata<=0;
        else if(en && !(|we)) begin
            if(addr[1:0]!=0) rdata<=0;
            else if(cfg_addr) rdata<=shadow[index];
            else if(addr>=12'h080 && addr<=12'h17c)
                rdata<=telemetry[((addr[8:2]-7'd32)*32)+:32];
            else case(addr)
                12'h000: rdata<=32'h59303434; // ASCII Y044
                12'h004: rdata<=32'h00010000;
                12'h008: rdata<=status;
                12'h00c: rdata<=faults;
                12'h010: rdata<=last_cmd;
                12'h014: rdata<={15'd0,owner,token};
                12'h018: rdata<={rejected,invalid};
                12'h01c: rdata<=life;
                default: rdata<=0;
            endcase
        end
    end
endmodule
