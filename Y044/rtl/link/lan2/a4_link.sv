`timescale 1ns/1ps
module a4_link #(
    parameter integer TIMEOUT_CYCLES=500
) (
    input wire clk, input wire rst_n, input wire lan2_clk, input wire [2:0] lan2_d,
    output wire [167:0] loss, output wire link_ok, output wire fresh,
    output wire [31:0] errors, output wire [8:0] last_seq
);
    import link_crc_pkg::*;
    wire rx_rst_n;
    reset_sync u_reset (
        .clk(lan2_clk), .arst_n(rst_n), .rst_n(rx_rst_n)
    );
    reg [23:0] hunt;
    reg [176:0] body;
    reg [15:0] crc;
    reg [14:0] check;
    reg [6:0] remain;
    reg push;
    reg [177:0] packet;
    wire [23:0] window={hunt[20:0],lan2_d};
    wire crc_ok=({check,lan2_d}=={crc,2'b01});
    always @(posedge lan2_clk) begin
        if(!rx_rst_n) begin
            hunt<=0; remain<=0; push<=0; body<=0; packet<=0;
            crc<=16'hffff; check<=0;
        end else begin
            push<=0;
            if(remain==0) begin
                hunt<=window;
                if(window==24'hd5a6c3) begin
                    remain<=65; crc<=16'hffff; hunt<=0;
                end
            end else begin
                remain<=remain-1'b1;
                if(remain>6) begin
                    body<={body[173:0],lan2_d};
                    crc<=crc16_3(crc,lan2_d);
                end else begin
                    check<={check[11:0],lan2_d};
                    if(remain==1) begin
                        packet<={crc_ok,body}; push<=1;
                    end
                end
            end
        end
    end
    wire [177:0] rx;
    wire valid,ready;
    frame_mailbox #(.W(178)) u_cdc (
        .s_clk(lan2_clk), .s_rst_n(rx_rst_n), .push(push), .payload(packet), .ready(ready),
        .d_clk(clk), .d_rst_n(rst_n), .valid(valid), .data(rx)
    );
    frame_guard #(
        .SEQ_W(9), .DATA_W(168), .TIMEOUT_CYCLES(TIMEOUT_CYCLES),
        .GOOD_FRAMES(3), .RESET_DATA({168{1'b1}})
    ) u_guard (
        .clk(clk), .rst_n(rst_n), .valid(valid), .frame_ok(rx[177]),
        .seq_in(rx[176:168]), .payload(rx[167:0]), .data(loss),
        .last_seq(last_seq), .fresh(fresh), .online(link_ok), .errors(errors)
    );
endmodule
