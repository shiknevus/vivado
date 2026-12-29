`timescale 1ns/1ps
// 4 samples per 10 ns chip using the two edges of 200 MHz. The falling-edge
// path locates the sync transition. The following rising edge samples data
// near its centre. Re-acquire the sampling phase on every microsecond frame.
module optical_rx (
    input wire fast_clk, input wire fast_rst_n, input wire serial,
    input wire clk, input wire rst_n, output wire [13:0] raw_v,raw_i,
    output wire fresh, output wire adc_ok, output wire [31:0] errors
);
    import link_crc_pkg::*;
    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [1:0] edge_pipe, bit_pipe;
    always @(negedge fast_clk) edge_pipe<={edge_pipe[0],serial};
    always @(posedge fast_clk) bit_pipe<={bit_pipe[0],serial};
    reg edge_mark;
    always @(posedge fast_clk) edge_mark<=edge_pipe[1];
    reg [3:0] low_run;
    reg active,skip,first,bad;
    reg [6:0] idx,sync_tail;
    reg [11:0] crc;
    reg [31:0] body;
    reg [32:0] packet;
    reg push;
    wire chip=bit_pipe[1];
    wire [11:0] next_crc=crc12_1(crc,first);
    always @(posedge fast_clk) begin
        if(!fast_rst_n) begin
            low_run<=0; active<=0; skip<=0; first<=0;
            bad<=0; idx<=0; sync_tail<=0; crc<=12'hfff;
            body<=0; packet<=0; push<=0;
        end else begin
            push<=0;
            if(edge_mark) low_run<=0;
            else if(low_run<15) low_run<=low_run+1'b1;
            if(!active) begin
                if(edge_mark && low_run>=7) begin
                    active<=1; skip<=1; idx<=0; bad<=!chip;
                    sync_tail<=7'b1110011;
                    crc<=12'hfff;
                end
            end else if(skip) skip<=0;
            else begin
                idx<=idx+1'b1;
                skip<=1;
                if(idx<7) begin
                    sync_tail<={sync_tail[5:0],1'b0};
                    if(chip!=sync_tail[6]) bad<=1;
                end else if(idx[0]) first<=chip;
                else begin
                    if(chip==first) bad<=1;
                    if(idx<=70) body<={body[30:0],first};
                    crc<=next_crc;
                    if(idx==94) begin
                        active<=0;
                        packet<={!bad && (chip!=first) && next_crc==0,body};
                        push<=1;
                    end
                end
            end
        end
    end
    wire [32:0] rx;
    wire valid, ready;
    frame_mailbox #(.W(33)) u_cdc (
        .s_clk(fast_clk), .s_rst_n(fast_rst_n), .push(push), .payload(packet), .ready(ready),
        .d_clk(clk), .d_rst_n(rst_n), .valid(valid), .data(rx)
    );
    wire [3:0] last_seq;
    frame_guard #(
        .SEQ_W(4), .DATA_W(28), .TIMEOUT_CYCLES(250), .GOOD_FRAMES(3)
    ) u_guard (
        .clk(clk), .rst_n(rst_n), .valid(valid), .frame_ok(rx[32]),
        .seq_in(rx[31:28]), .payload(rx[27:0]), .data({raw_v,raw_i}),
        .last_seq(last_seq), .fresh(fresh), .online(adc_ok), .errors(errors)
    );
endmodule
