`timescale 1ns/1ps
// Proposed pair format for the 155M optical module. 100 Mchip/s, 100 chips
// per sample pair. A deliberate Manchester violation uniquely marks sync.
// Payload = sequence[3:0], voltage[13:0], current[13:0], CRC-12. MSB first.
module optical_tx (
    input wire clk, input wire rst_n, input wire pair_valid,
    input wire [13:0] raw_v,raw_i,output reg serial
);
    import link_crc_pkg::*;
    reg [7:0] t;
    reg [11:0] comma;
    reg [31:0] data;
    reg [3:0] seq_no;
    reg [11:0] crc;
    wire next_bit=(t<152) ? data[31] : crc[11];
    always @(posedge clk) begin
        if(!rst_n) begin
            t<=200; serial<=0; seq_no<=0;
            data<=0; crc<=12'hfff; comma<=0;
        end else begin
            if(t<200) begin
                t<=t+1'b1;
                if(t<24) begin
                    if(!t[0]) begin serial<=comma[11]; comma<={comma[10:0],1'b0}; end
                end else if(t[1:0]==0) serial<=next_bit;
                else if(t[1:0]==2) begin
                    serial<=~next_bit;
                    data<={data[30:0],1'b0};
                    if(t<152) crc<=crc12_1(crc,data[31]);
                    else crc<={crc[10:0],1'b0};
                end
            end
            if(pair_valid) begin
                t<=0; comma<=12'b000011110011;
                data<={seq_no,raw_v,raw_i}; seq_no<=seq_no+1'b1;
                crc<=12'hfff;
            end
        end
    end
endmodule
