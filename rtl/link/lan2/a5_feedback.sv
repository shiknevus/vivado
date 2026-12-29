`timescale 1ns/1ps
// A5 LAN2 point-to-point proposal, not Ethernet. 3 source-synchronous lanes.
// Data changes on falling clock, captured on rising clock, 73 beats/frame.
// 24-bit comma, 9-bit sequence, 168-bit loss bitmap, CRC16 and 2-bit trailer.
module a5_feedback(
    input wire clk, input wire rst_n, input wire [167:0] loss,
    output reg link_clk, output reg [2:0] link_d
);
    import link_crc_pkg::*;
    localparam [23:0] SYNC=24'hd5a6c3;
    reg [6:0] slot;
    reg [23:0] sync_sr;
    reg [176:0] frame;
    reg [8:0] seq_no;
    reg [15:0] crc;
    reg [17:0] check;
    wire [15:0] next_crc=crc16_3(crc,frame[176:174]);
    always @(posedge clk) begin
        if(!rst_n) begin
            slot<=0; link_clk<=0; link_d<=0; sync_sr<=SYNC;
            seq_no<=0; crc<=16'hffff; frame<=0; check<=0;
        end else begin
            link_clk<=~link_clk;
            if(link_clk) begin
                if(slot<8) begin
                    link_d<=sync_sr[23:21];
                    sync_sr<={sync_sr[20:0],3'b0};
                    crc<=16'hffff;
                    if(slot==7) begin
                        frame<={seq_no,loss};
                        seq_no<=seq_no+1'b1;
                    end
                end else if(slot<67) begin
                    link_d<=frame[176:174];
                    frame<={frame[173:0],3'b0};
                    crc<=next_crc;
                    check<={next_crc,2'b01};
                end else begin
                    link_d<=check[17:15];
                    check<={check[14:0],3'b000};
                    sync_sr<=SYNC;
                end
                if(slot==72) slot<=0;
                else slot<=slot+1'b1;
            end
        end
    end
endmodule