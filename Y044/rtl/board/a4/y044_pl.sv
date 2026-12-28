`timescale 1ns/1ps
// A4 fabric at the PS BRAM interface. All electrical signals are normalized.
// Never override the production time constants in board builds.
module y044_pl #(
    parameter integer REST_US=300000000,
    parameter integer GUARD_US=1000000,
    parameter integer STABLE_US=10000
) (
    input wire ctrl_clk, fast_clk, fast_reset_n, regbus_en, regbus_rst,
    input wire [0:0] ctrl_reset_n,
    input wire [11:0] regbus_addr,
    input wire [3:0] regbus_we,
    input wire [31:0] regbus_din,
    output wire [31:0] regbus_dout,
    input wire lan2_clk,input wire [2:0] lan2_d,
    input wire xt21_fiber_rx,
    output wire [45:0] ap3_tx,ap4_tx,ap5_tx,ap6_tx,
    input wire [22:12] ap7_rx_n, output wire [11:1] ap7_tx,

    output wire xs10_6_close1,xs10_7_open1,xs11_6_close2,xs11_7_open2,
    output wire xs12_1_red,xs12_2_green,xs12_3_power,xs12_6_yellow,xs12_7_buzzer,
    input wire xs12_4_dev2_ok,xs12_8_power_fb,xs12_9_earth2,
    input wire xs13_1_closed1,xs13_2_remote1,xs13_3_earth1,xs13_4_remote2,
    input wire xs13_6_closed2,xs13_7_work1,xs13_8_dev1_ok,xs13_9_work2,

    // Task-book permits without confirmed pins on the 970/967 drawings.
    input wire safety_chain_ok,plc_ok,total_fault,remote_select,
    output wire plc_enable_n,room_v_fv,room_i_fv
);
    wire rst_n,fast_rst_n;
    reset_sync u_reset (
        .clk(ctrl_clk), .arst_n(ctrl_reset_n[0] && !regbus_rst), .rst_n(rst_n)
    );
    reset_sync u_fast_reset (
        .clk(fast_clk), .arst_n(fast_reset_n), .rst_n(fast_rst_n)
    );
    wire [167:0] loss,triggers;
    wire link_ok,link_fresh,adc_ok,adc_fresh;
    wire [31:0] link_errors,adc_errors;
    wire [8:0] link_seq;
    wire [13:0] raw_v,raw_i;
    a4_link u_link (
        .clk(ctrl_clk), .rst_n(rst_n), .lan2_clk(lan2_clk), .lan2_d(lan2_d), .loss(loss),
        .link_ok(link_ok), .fresh(link_fresh), .errors(link_errors), .last_seq(link_seq)
    );
    optical_rx u_rx (
        .fast_clk(fast_clk), .fast_rst_n(fast_rst_n), .serial(xt21_fiber_rx), .clk(ctrl_clk),
        .rst_n(rst_n), .raw_v(raw_v), .raw_i(raw_i), .fresh(adc_fresh), .adc_ok(adc_ok),
        .errors(adc_errors)
    );
    wire [4:0] h1={xs13_8_dev1_ok,xs13_3_earth1,xs13_7_work1,xs13_1_closed1,xs13_2_remote1};
    wire [4:0] h2={xs12_4_dev2_ok,xs12_9_earth2,xs13_9_work2,xs13_6_closed2,xs13_4_remote2};
    wire [5:0] trip_pins={total_fault,ap7_rx_n[16],ap7_rx_n[18],ap7_rx_n[17],ap7_rx_n[19],ap7_rx_n[15]};
    wire reply,healthy,reset_light,ov_light,oc_light;
    y044_control #(.REST_US(REST_US),.GUARD_US(GUARD_US),.STABLE_US(STABLE_US)) u_control(
        .clk(ctrl_clk),.rst_n(rst_n),
        .bus_en(regbus_en),.bus_we(regbus_we),.bus_addr(regbus_addr),
        .bus_wdata(regbus_din),.bus_rdata(regbus_dout),
        .trip_pins(trip_pins),.ext_reset_n(ap7_rx_n[12]),
        .ext_enable_n(ap7_rx_n[13]),.ext_time_n(ap7_rx_n[14]),
        .plc_ok_i(plc_ok),.safety_ok_i(safety_chain_ok),.remote_i(remote_select),
        .power_fb_i(xs12_8_power_fb),.h1_i(h1),.h2_i(h2),
        .link_ok(link_ok),.link_fresh(link_fresh),.loss(loss),
        .link_errors(link_errors),.link_seq(link_seq),
        .adc_ok(adc_ok),.adc_fresh(adc_fresh),.raw_v(raw_v),.raw_i(raw_i),.adc_errors(adc_errors),
        .triggers(triggers),.reply(reply),.healthy(healthy),.plc_enable_n(plc_enable_n),
        .reset_light(reset_light),.ov_light(ov_light),.oc_light(oc_light),
        .power_on(xs12_3_power),.coils({xs11_7_open2,xs11_6_close2,xs10_7_open1,xs10_6_close1}),
        .red(xs12_1_red),.yellow(xs12_6_yellow),.green(xs12_2_green),.buzzer(xs12_7_buzzer),
        .room_v_fv(room_v_fv),.room_i_fv(room_i_fv));
    assign ap3_tx={4'd0,triggers[41:0]};
    assign ap4_tx={4'd0,triggers[83:42]};
    assign ap5_tx={4'd0,triggers[125:84]};
    assign ap6_tx={4'd0,triggers[167:126]};
    // Light=1. XS1 lacks an approved discharge control sequence, keep dark.
    // XS2/3 mirror XS11/10. XS7..9 and the 16 spare module fibers are dark.
    assign ap7_tx={ov_light,oc_light,3'd0,reply,reset_light,healthy,oc_light,ov_light,1'b0};
endmodule
