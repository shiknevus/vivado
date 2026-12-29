`timescale 1ns/1ps
module cabinet #(
    parameter integer COIL_US=100000, FB_US=2000000
) (
    input wire clk,rst_n,tick_us,clear,
    input wire heartbeat,safety_ok,power_fb,close_permit,
    input wire [4:0] h1,h2, input wire [7:0] cmd,
    output wire [3:0] permits,coils, output wire [1:0] closed_ok,busy,
    output wire [2:0] failed, output reg power_on
);
    import y044_pkg::*;
    reg [31:0] timeout_left,off_left;
    reg power_fail,was_good;
    assign failed[2]=power_fail;
    always @(posedge clk) begin
        if(!rst_n) begin
            power_on<=0; timeout_left<=0; power_fail<=0; was_good<=0; off_left<=FB_US;
        end else begin
            if(clear && !power_fb && !power_on) power_fail<=0;
            // Detect welded or inverted feedback as well as failure to pick up.
            if(power_on || !power_fb) off_left<=FB_US;
            else if(off_left==0) power_fail<=1;
            else if(tick_us) off_left<=off_left-1'b1;
            if(!heartbeat || !safety_ok || cmd==CMD_OFF) begin
                power_on<=0; timeout_left<=0; was_good<=0;
            end else if(cmd==CMD_ON && !power_on && !power_fail && !power_fb) begin
                power_on<=1; timeout_left<=FB_US; was_good<=0;
            end else if(power_on) begin
                if(power_fb) begin was_good<=1; timeout_left<=0; end
                else if(was_good || timeout_left==0) begin
                    power_on<=0; power_fail<=1; was_good<=0;
                end else if(tick_us) timeout_left<=timeout_left-1'b1;
            end
        end
    end
    wire keep_close=close_permit && !clear && heartbeat && safety_ok;
    wire cancel_close=cmd==CMD_STOP || cmd==CMD_OFF || cmd==CMD_CLEAR;
    breaker #(.COIL_US(COIL_US),.FB_US(FB_US)) u_h1 (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .clear(clear), .fb(h1),
        .close_permit(keep_close), .close_cmd(cmd==CMD_CLOSE1), .open_cmd(cmd==CMD_OPEN1),
        .cancel_close(cancel_close), .can_close(permits[0]), .can_open(permits[1]),
        .closed_ok(closed_ok[0]), .close_out(coils[0]), .open_out(coils[1]), .busy(busy[0]),
        .failed(failed[0])
    );
    breaker #(.COIL_US(COIL_US),.FB_US(FB_US)) u_h2 (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .clear(clear), .fb(h2),
        .close_permit(keep_close), .close_cmd(cmd==CMD_CLOSE2), .open_cmd(cmd==CMD_OPEN2),
        .cancel_close(cancel_close), .can_close(permits[2]), .can_open(permits[3]),
        .closed_ok(closed_ok[1]), .close_out(coils[2]), .open_out(coils[3]), .busy(busy[1]),
        .failed(failed[1])
    );
endmodule
