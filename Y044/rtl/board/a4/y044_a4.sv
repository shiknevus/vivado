`timescale 1ns/1ps
// Integration boundary for A4. Signal names include the connector positions
// from the 2026-12-23 EPLAN export. They are logical levels, NOT BGA pins.
// These board-independent ports still require an approved electrical adapter.
module y044_a4 (
    inout wire [14:0] DDR_addr, inout wire [2:0] DDR_ba,
    inout wire DDR_cas_n,DDR_ck_n,DDR_ck_p,DDR_cke,DDR_cs_n,
    inout wire [3:0] DDR_dm, inout wire [31:0] DDR_dq,
    inout wire [3:0] DDR_dqs_n,DDR_dqs_p,
    inout wire DDR_odt,DDR_ras_n,DDR_reset_n,DDR_we_n,
    inout wire FIXED_IO_ddr_vrn,FIXED_IO_ddr_vrp,
    inout wire [53:0] FIXED_IO_mio,
    inout wire FIXED_IO_ps_clk,FIXED_IO_ps_porb,FIXED_IO_ps_srstb,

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
    wire ctrl_clk,fast_clk,fast_reset_n,regbus_clk,regbus_en,regbus_rst;
    wire [0:0] ctrl_reset_n;
    wire [11:0] regbus_addr;
    wire [3:0] regbus_we;
    wire [31:0] regbus_din,regbus_dout;
    y044_ps_wrapper u_ps (
        .DDR_addr(DDR_addr), .DDR_ba(DDR_ba), .DDR_cas_n(DDR_cas_n), .DDR_ck_n(DDR_ck_n),
        .DDR_ck_p(DDR_ck_p), .DDR_cke(DDR_cke), .DDR_cs_n(DDR_cs_n), .DDR_dm(DDR_dm),
        .DDR_dq(DDR_dq), .DDR_dqs_n(DDR_dqs_n), .DDR_dqs_p(DDR_dqs_p), .DDR_odt(DDR_odt),
        .DDR_ras_n(DDR_ras_n), .DDR_reset_n(DDR_reset_n), .DDR_we_n(DDR_we_n),
        .FIXED_IO_ddr_vrn(FIXED_IO_ddr_vrn), .FIXED_IO_ddr_vrp(FIXED_IO_ddr_vrp),
        .FIXED_IO_mio(FIXED_IO_mio), .FIXED_IO_ps_clk(FIXED_IO_ps_clk),
        .FIXED_IO_ps_porb(FIXED_IO_ps_porb), .FIXED_IO_ps_srstb(FIXED_IO_ps_srstb),
        .ctrl_clk(ctrl_clk), .ctrl_reset_n(ctrl_reset_n), .fast_clk(fast_clk),
        .fast_reset_n(fast_reset_n), .regbus_addr(regbus_addr), .regbus_clk(regbus_clk),
        .regbus_din(regbus_din), .regbus_dout(regbus_dout), .regbus_en(regbus_en),
        .regbus_rst(regbus_rst), .regbus_we(regbus_we)
    );
    y044_pl u_pl (
        .ctrl_clk(ctrl_clk), .fast_clk(fast_clk), .fast_reset_n(fast_reset_n),
        .regbus_en(regbus_en), .regbus_rst(regbus_rst), .ctrl_reset_n(ctrl_reset_n),
        .regbus_addr(regbus_addr), .regbus_we(regbus_we), .regbus_din(regbus_din),
        .regbus_dout(regbus_dout), .lan2_clk(lan2_clk), .lan2_d(lan2_d),
        .xt21_fiber_rx(xt21_fiber_rx), .ap3_tx(ap3_tx), .ap4_tx(ap4_tx), .ap5_tx(ap5_tx),
        .ap6_tx(ap6_tx), .ap7_rx_n(ap7_rx_n), .ap7_tx(ap7_tx), .xs10_6_close1(xs10_6_close1),
        .xs10_7_open1(xs10_7_open1), .xs11_6_close2(xs11_6_close2), .xs11_7_open2(xs11_7_open2),
        .xs12_1_red(xs12_1_red), .xs12_2_green(xs12_2_green), .xs12_3_power(xs12_3_power),
        .xs12_6_yellow(xs12_6_yellow), .xs12_7_buzzer(xs12_7_buzzer),
        .xs12_4_dev2_ok(xs12_4_dev2_ok), .xs12_8_power_fb(xs12_8_power_fb),
        .xs12_9_earth2(xs12_9_earth2), .xs13_1_closed1(xs13_1_closed1),
        .xs13_2_remote1(xs13_2_remote1), .xs13_3_earth1(xs13_3_earth1),
        .xs13_4_remote2(xs13_4_remote2), .xs13_6_closed2(xs13_6_closed2),
        .xs13_7_work1(xs13_7_work1), .xs13_8_dev1_ok(xs13_8_dev1_ok), .xs13_9_work2(xs13_9_work2),
        .safety_chain_ok(safety_chain_ok), .plc_ok(plc_ok), .total_fault(total_fault),
        .remote_select(remote_select), .plc_enable_n(plc_enable_n), .room_v_fv(room_v_fv),
        .room_i_fv(room_i_fv)
    );
endmodule
