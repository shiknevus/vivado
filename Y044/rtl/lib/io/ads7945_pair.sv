`timescale 1ns/1ps
// Optional A3 sample source for the 1032 board, schematic U42.
// 200 MHz fabric clock. TI SBAS539B, Table 1 and Fig. 81. In 16-clock
// mode the MSB presented at CS falling belongs to the PREVIOUS conversion.
// CH SEL changes between rising edges 1 and 2, never in acquisition.
module ads7945_pair(
    input wire clk, input wire rst_n, input wire miso,
    output reg cs_n, output reg sclk, output reg ch_sel, output wire pden,
    output reg [13:0] raw_i,raw_v, output reg pair_valid
);
    assign pden=1'b0;
    reg [6:0] t;
    reg [2:0] div5;
    reg [13:0] sr;
    reg [13:0] prev_i;
    reg sampled_ch,primed;
    always @(posedge clk) begin
        if(!rst_n) begin
            t<=0; div5<=0; cs_n<=1; sclk<=0; ch_sel<=0; sampled_ch<=0;
            sr<=0; prev_i<=0; raw_v<=0; raw_i<=0; primed<=0; pair_valid<=0;
        end else begin
            pair_valid<=0;
            t<=(t==99) ? 0 : t+1'b1;
            div5<=(div5==4) ? 0 : div5+1'b1;
            if(t==0) begin cs_n<=0; sampled_ch<=ch_sel; end
            if(t==5) ch_sel<=~sampled_ch;
            if(t<80 && div5==3) sclk<=1;
            if(t>0 && t<=80 && div5==0) begin
                sclk<=0;                         // Sample old SDO before it changes
                if(t<=70) sr<={sr[12:0],miso};
            end
            if(t==83) begin
                cs_n<=1;
                if(sampled_ch) begin
                    prev_i<=sr; primed<=1;
                end else if(primed) begin
                    raw_i<=prev_i; raw_v<=sr; pair_valid<=1;
                end
            end
        end
    end
endmodule