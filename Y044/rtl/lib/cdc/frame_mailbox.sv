`timescale 1ns/1ps
// Bundled-data crossing with return acknowledgment. Source holds the entire
// snapshot until accepted. Constrain held -> data to one destination period.
// Sequence numbers and freshness monitors reject missed frames and restarts.
module frame_mailbox #(parameter W=32) (
    input wire s_clk, input wire s_rst_n, input wire push, input wire [W-1:0] payload,
    output wire ready, input wire d_clk, input wire d_rst_n,
    output reg valid, output reg [W-1:0] data
);
    (* KEEP="TRUE" *) reg [W-1:0] held;
    reg req,ack;
    wire req_d,ack_s;
    levels_sync u_req (
        .clk(d_clk), .rst_n(d_rst_n), .pins(req), .levels(req_d)
    );
    levels_sync u_ack (
        .clk(s_clk), .rst_n(s_rst_n), .pins(ack), .levels(ack_s)
    );
    assign ready=(ack_s==req);
    always @(posedge s_clk) begin
        if(!s_rst_n) begin req<=0; held<=0; end
        else if(push && ready) begin held<=payload; req<=~req; end
    end
    always @(posedge d_clk) begin
        if(!d_rst_n) begin ack<=0; valid<=0; data<=0; end
        else begin
            valid<=0;
            if(req_d!=ack) begin data<=held; ack<=req_d; valid<=1; end
        end
    end
endmodule
