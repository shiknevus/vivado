`timescale 1ns/1ps
// All these levels are normalized contacts, not FPGA pad polarities.
// H1/H2 use identical, independent one-shot channels. A remote OPEN cancels
// CLOSE. No feedback retry and no automatic reclosing on fault recovery.
module breaker #(
    parameter integer COIL_US=100000,
    parameter integer FB_US=2000000
) (
    input wire clk,rst_n,tick_us,clear,
    input wire [4:0] fb, // healthy, earthed, in service, closed, remote
    input wire close_permit, close_cmd, open_cmd, cancel_close,
    output wire can_close,can_open,closed_ok,
    output wire close_out,open_out,busy,output reg failed
);
    wire switch_ok=fb[4] && !fb[3] && fb[2] && fb[0];
    reg opening;
    reg [31:0] coil_left, timeout_left;
    assign busy=timeout_left!=0;
    assign closed_ok=fb[1] && switch_ok;
    assign can_close=close_permit && switch_ok && !fb[1] && !busy && !failed;
    assign can_open=fb[0] && !(opening && busy);
    assign close_out=rst_n && !opening && coil_left!=0 && close_permit && switch_ok && !cancel_close;
    assign open_out=rst_n && opening && coil_left!=0 && fb[0];
    wire acknowledged=opening ? !fb[1] : fb[1];
    always @(posedge clk) begin
        if(!rst_n) begin
            opening<=0; coil_left<=0; timeout_left<=0; failed<=0;
        end else if(open_cmd && can_open) begin
            opening<=1; coil_left<=COIL_US; timeout_left<=FB_US;
        end else if(close_cmd && can_close) begin
            opening<=0; coil_left<=COIL_US; timeout_left<=FB_US;
        end else if(busy) begin
            if((!opening && (cancel_close || !(close_permit && switch_ok))) || !fb[0]) begin
                coil_left<=0; timeout_left<=0; failed<=1;
            end else if(acknowledged && coil_left==0) timeout_left<=0;
            else if(tick_us) begin
                if(coil_left!=0) coil_left<=coil_left-1'b1;
                timeout_left<=timeout_left-1'b1;
                if(timeout_left==1) begin
                    failed<=!acknowledged || failed;
                    coil_left<=0;
                end
            end
        end else if(clear) failed<=0;
    end
endmodule