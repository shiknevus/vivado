`timescale 1ns/1ps
// 512 sample, 1 MHz circular recorder. Capture pre-trigger data while
// armed, freeze on falling output, first fault, or software snapshot.
module trace_recorder(
    input wire clk,rst_n,arm,freeze,sample,
    input wire [15:0] v_q,i_q, input wire [8:0] read_index,
    output reg [31:0] rd, output wire [31:0] info
);
    (* ram_style="block" *) reg [31:0] mem[0:511];
    reg [8:0] head;
    reg [9:0] filled;
    reg frozen;
    assign info={frozen,5'b0,filled,7'b0,head};
    always @(posedge clk) begin
        rd<=mem[read_index];
        if(!rst_n) begin head<=0; filled<=0; frozen<=1; end
        else if(freeze) frozen<=1;
        else if(arm) begin head<=0; filled<=0; frozen<=0; end
        else if(!frozen && sample) begin
            mem[head]<={v_q,i_q};
            head<=head+1'b1;
            if(filled<512) filled<=filled+1'b1;
        end
    end
endmodule
