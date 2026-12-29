//Copyright 1986-2018 Xilinx, Inc. All Rights Reserved.
//--------------------------------------------------------------------------------
//Tool Version: Vivado v.2018.3 (win64) Build 2405991 Thu Dec  6 23:38:27 MST 2018
//Date        : Wed Jun 24 11:18:39 2026
//Host        : LAPTOP-18E649SJ running 64-bit major release  (build 9200)
//Command     : generate_target system_wrapper.bd
//Design      : system_wrapper
//Purpose     : IP block netlist
//--------------------------------------------------------------------------------
`timescale 1 ps / 1 ps

module system_wrapper
   (BRAM_PORTB_0_addr,
    BRAM_PORTB_0_clk,
    BRAM_PORTB_0_din,
    BRAM_PORTB_0_dout,
    BRAM_PORTB_0_en,
    BRAM_PORTB_0_rst,
    BRAM_PORTB_0_we,
    DDR_addr,
    DDR_ba,
    DDR_cas_n,
    DDR_ck_n,
    DDR_ck_p,
    DDR_cke,
    DDR_cs_n,
    DDR_dm,
    DDR_dq,
    DDR_dqs_n,
    DDR_dqs_p,
    DDR_odt,
    DDR_ras_n,
    DDR_reset_n,
    DDR_we_n,
    FIXED_IO_ddr_vrn,
    FIXED_IO_ddr_vrp,
    FIXED_IO_mio,
    FIXED_IO_ps_clk,
    FIXED_IO_ps_porb,
    FIXED_IO_ps_srstb,
    UART_0_rxd,
    UART_0_txd,
    UART_1_rxd,
    UART_1_txd,
    pl_clk_100m,
    pl_data0_0,
    pl_data10_0,
    pl_data11_0,
    pl_data12_0,
    pl_data13_0,
    pl_data14_0,
    pl_data15_0,
    pl_data16_0,
    pl_data17_0,
    pl_data18_0,
    pl_data19_0,
    pl_data1_0,
    pl_data20_0,
    pl_data21_0,
    pl_data22_0,
    pl_data23_0,
    pl_data24_0,
    pl_data25_0,
    pl_data26_0,
    pl_data27_0,
    pl_data28_0,
    pl_data29_0,
    pl_data2_0,
    pl_data30_0,
    pl_data31_0,
    pl_data32_0,
    pl_data33_0,
    pl_data34_0,
    pl_data35_0,
    pl_data36_0,
    pl_data37_0,
    pl_data38_0,
    pl_data39_0,
    pl_data3_0,
    pl_data40_0,
    pl_data41_0,
    pl_data42_0,
    pl_data43_0,
    pl_data44_0,
    pl_data45_0,
    pl_data46_0,
    pl_data47_0,
    pl_data48_0,
    pl_data49_0,
    pl_data4_0,
    pl_data50_0,
    pl_data51_0,
    pl_data52_0,
    pl_data53_0,
    pl_data54_0,
    pl_data55_0,
    pl_data56_0,
    pl_data57_0,
    pl_data58_0,
    pl_data59_0,
    pl_data5_0,
    pl_data60_0,
    pl_data61_0,
    pl_data62_0,
    pl_data63_0,
    pl_data6_0,
    pl_data7_0,
    pl_data8_0,
    pl_data9_0,
    pl_rst_n,
    ps_data0_0,
    ps_data10_0,
    ps_data11_0,
    ps_data12_0,
    ps_data13_0,
    ps_data14_0,
    ps_data15_0,
    ps_data16_0,
    ps_data17_0,
    ps_data18_0,
    ps_data19_0,
    ps_data1_0,
    ps_data20_0,
    ps_data21_0,
    ps_data22_0,
    ps_data23_0,
    ps_data24_0,
    ps_data25_0,
    ps_data26_0,
    ps_data27_0,
    ps_data28_0,
    ps_data29_0,
    ps_data2_0,
    ps_data30_0,
    ps_data31_0,
    ps_data32_0,
    ps_data33_0,
    ps_data34_0,
    ps_data35_0,
    ps_data36_0,
    ps_data37_0,
    ps_data38_0,
    ps_data39_0,
    ps_data3_0,
    ps_data40_0,
    ps_data41_0,
    ps_data42_0,
    ps_data43_0,
    ps_data44_0,
    ps_data45_0,
    ps_data46_0,
    ps_data47_0,
    ps_data48_0,
    ps_data49_0,
    ps_data4_0,
    ps_data50_0,
    ps_data51_0,
    ps_data52_0,
    ps_data53_0,
    ps_data54_0,
    ps_data55_0,
    ps_data56_0,
    ps_data57_0,
    ps_data58_0,
    ps_data59_0,
    ps_data5_0,
    ps_data60_0,
    ps_data61_0,
    ps_data62_0,
    ps_data63_0,
    ps_data6_0,
    ps_data7_0,
    ps_data8_0,
    ps_data9_0);
  input [31:0]BRAM_PORTB_0_addr;
  input BRAM_PORTB_0_clk;
  input [31:0]BRAM_PORTB_0_din;
  output [31:0]BRAM_PORTB_0_dout;
  input BRAM_PORTB_0_en;
  input BRAM_PORTB_0_rst;
  input [3:0]BRAM_PORTB_0_we;
  inout [14:0]DDR_addr;
  inout [2:0]DDR_ba;
  inout DDR_cas_n;
  inout DDR_ck_n;
  inout DDR_ck_p;
  inout DDR_cke;
  inout DDR_cs_n;
  inout [3:0]DDR_dm;
  inout [31:0]DDR_dq;
  inout [3:0]DDR_dqs_n;
  inout [3:0]DDR_dqs_p;
  inout DDR_odt;
  inout DDR_ras_n;
  inout DDR_reset_n;
  inout DDR_we_n;
  inout FIXED_IO_ddr_vrn;
  inout FIXED_IO_ddr_vrp;
  inout [53:0]FIXED_IO_mio;
  inout FIXED_IO_ps_clk;
  inout FIXED_IO_ps_porb;
  inout FIXED_IO_ps_srstb;
  input UART_0_rxd;
  output UART_0_txd;
  input UART_1_rxd;
  output UART_1_txd;
  input pl_clk_100m;
  input [31:0]pl_data0_0;
  input [31:0]pl_data10_0;
  input [31:0]pl_data11_0;
  input [31:0]pl_data12_0;
  input [31:0]pl_data13_0;
  input [31:0]pl_data14_0;
  input [31:0]pl_data15_0;
  input [31:0]pl_data16_0;
  input [31:0]pl_data17_0;
  input [31:0]pl_data18_0;
  input [31:0]pl_data19_0;
  input [31:0]pl_data1_0;
  input [31:0]pl_data20_0;
  input [31:0]pl_data21_0;
  input [31:0]pl_data22_0;
  input [31:0]pl_data23_0;
  input [31:0]pl_data24_0;
  input [31:0]pl_data25_0;
  input [31:0]pl_data26_0;
  input [31:0]pl_data27_0;
  input [31:0]pl_data28_0;
  input [31:0]pl_data29_0;
  input [31:0]pl_data2_0;
  input [31:0]pl_data30_0;
  input [31:0]pl_data31_0;
  input [31:0]pl_data32_0;
  input [31:0]pl_data33_0;
  input [31:0]pl_data34_0;
  input [31:0]pl_data35_0;
  input [31:0]pl_data36_0;
  input [31:0]pl_data37_0;
  input [31:0]pl_data38_0;
  input [31:0]pl_data39_0;
  input [31:0]pl_data3_0;
  input [31:0]pl_data40_0;
  input [31:0]pl_data41_0;
  input [31:0]pl_data42_0;
  input [31:0]pl_data43_0;
  input [31:0]pl_data44_0;
  input [31:0]pl_data45_0;
  input [31:0]pl_data46_0;
  input [31:0]pl_data47_0;
  input [31:0]pl_data48_0;
  input [31:0]pl_data49_0;
  input [31:0]pl_data4_0;
  input [31:0]pl_data50_0;
  input [31:0]pl_data51_0;
  input [31:0]pl_data52_0;
  input [31:0]pl_data53_0;
  input [31:0]pl_data54_0;
  input [31:0]pl_data55_0;
  input [31:0]pl_data56_0;
  input [31:0]pl_data57_0;
  input [31:0]pl_data58_0;
  input [31:0]pl_data59_0;
  input [31:0]pl_data5_0;
  input [31:0]pl_data60_0;
  input [31:0]pl_data61_0;
  input [31:0]pl_data62_0;
  input [31:0]pl_data63_0;
  input [31:0]pl_data6_0;
  input [31:0]pl_data7_0;
  input [31:0]pl_data8_0;
  input [31:0]pl_data9_0;
  input pl_rst_n;
  output [31:0]ps_data0_0;
  output [31:0]ps_data10_0;
  output [31:0]ps_data11_0;
  output [31:0]ps_data12_0;
  output [31:0]ps_data13_0;
  output [31:0]ps_data14_0;
  output [31:0]ps_data15_0;
  output [31:0]ps_data16_0;
  output [31:0]ps_data17_0;
  output [31:0]ps_data18_0;
  output [31:0]ps_data19_0;
  output [31:0]ps_data1_0;
  output [31:0]ps_data20_0;
  output [31:0]ps_data21_0;
  output [31:0]ps_data22_0;
  output [31:0]ps_data23_0;
  output [31:0]ps_data24_0;
  output [31:0]ps_data25_0;
  output [31:0]ps_data26_0;
  output [31:0]ps_data27_0;
  output [31:0]ps_data28_0;
  output [31:0]ps_data29_0;
  output [31:0]ps_data2_0;
  output [31:0]ps_data30_0;
  output [31:0]ps_data31_0;
  output [31:0]ps_data32_0;
  output [31:0]ps_data33_0;
  output [31:0]ps_data34_0;
  output [31:0]ps_data35_0;
  output [31:0]ps_data36_0;
  output [31:0]ps_data37_0;
  output [31:0]ps_data38_0;
  output [31:0]ps_data39_0;
  output [31:0]ps_data3_0;
  output [31:0]ps_data40_0;
  output [31:0]ps_data41_0;
  output [31:0]ps_data42_0;
  output [31:0]ps_data43_0;
  output [31:0]ps_data44_0;
  output [31:0]ps_data45_0;
  output [31:0]ps_data46_0;
  output [31:0]ps_data47_0;
  output [31:0]ps_data48_0;
  output [31:0]ps_data49_0;
  output [31:0]ps_data4_0;
  output [31:0]ps_data50_0;
  output [31:0]ps_data51_0;
  output [31:0]ps_data52_0;
  output [31:0]ps_data53_0;
  output [31:0]ps_data54_0;
  output [31:0]ps_data55_0;
  output [31:0]ps_data56_0;
  output [31:0]ps_data57_0;
  output [31:0]ps_data58_0;
  output [31:0]ps_data59_0;
  output [31:0]ps_data5_0;
  output [31:0]ps_data60_0;
  output [31:0]ps_data61_0;
  output [31:0]ps_data62_0;
  output [31:0]ps_data63_0;
  output [31:0]ps_data6_0;
  output [31:0]ps_data7_0;
  output [31:0]ps_data8_0;
  output [31:0]ps_data9_0;

  wire [31:0]BRAM_PORTB_0_addr;
  wire BRAM_PORTB_0_clk;
  wire [31:0]BRAM_PORTB_0_din;
  wire [31:0]BRAM_PORTB_0_dout;
  wire BRAM_PORTB_0_en;
  wire BRAM_PORTB_0_rst;
  wire [3:0]BRAM_PORTB_0_we;
  wire [14:0]DDR_addr;
  wire [2:0]DDR_ba;
  wire DDR_cas_n;
  wire DDR_ck_n;
  wire DDR_ck_p;
  wire DDR_cke;
  wire DDR_cs_n;
  wire [3:0]DDR_dm;
  wire [31:0]DDR_dq;
  wire [3:0]DDR_dqs_n;
  wire [3:0]DDR_dqs_p;
  wire DDR_odt;
  wire DDR_ras_n;
  wire DDR_reset_n;
  wire DDR_we_n;
  wire FIXED_IO_ddr_vrn;
  wire FIXED_IO_ddr_vrp;
  wire [53:0]FIXED_IO_mio;
  wire FIXED_IO_ps_clk;
  wire FIXED_IO_ps_porb;
  wire FIXED_IO_ps_srstb;
  wire UART_0_rxd;
  wire UART_0_txd;
  wire UART_1_rxd;
  wire UART_1_txd;
  wire pl_clk_100m;
  wire [31:0]pl_data0_0;
  wire [31:0]pl_data10_0;
  wire [31:0]pl_data11_0;
  wire [31:0]pl_data12_0;
  wire [31:0]pl_data13_0;
  wire [31:0]pl_data14_0;
  wire [31:0]pl_data15_0;
  wire [31:0]pl_data16_0;
  wire [31:0]pl_data17_0;
  wire [31:0]pl_data18_0;
  wire [31:0]pl_data19_0;
  wire [31:0]pl_data1_0;
  wire [31:0]pl_data20_0;
  wire [31:0]pl_data21_0;
  wire [31:0]pl_data22_0;
  wire [31:0]pl_data23_0;
  wire [31:0]pl_data24_0;
  wire [31:0]pl_data25_0;
  wire [31:0]pl_data26_0;
  wire [31:0]pl_data27_0;
  wire [31:0]pl_data28_0;
  wire [31:0]pl_data29_0;
  wire [31:0]pl_data2_0;
  wire [31:0]pl_data30_0;
  wire [31:0]pl_data31_0;
  wire [31:0]pl_data32_0;
  wire [31:0]pl_data33_0;
  wire [31:0]pl_data34_0;
  wire [31:0]pl_data35_0;
  wire [31:0]pl_data36_0;
  wire [31:0]pl_data37_0;
  wire [31:0]pl_data38_0;
  wire [31:0]pl_data39_0;
  wire [31:0]pl_data3_0;
  wire [31:0]pl_data40_0;
  wire [31:0]pl_data41_0;
  wire [31:0]pl_data42_0;
  wire [31:0]pl_data43_0;
  wire [31:0]pl_data44_0;
  wire [31:0]pl_data45_0;
  wire [31:0]pl_data46_0;
  wire [31:0]pl_data47_0;
  wire [31:0]pl_data48_0;
  wire [31:0]pl_data49_0;
  wire [31:0]pl_data4_0;
  wire [31:0]pl_data50_0;
  wire [31:0]pl_data51_0;
  wire [31:0]pl_data52_0;
  wire [31:0]pl_data53_0;
  wire [31:0]pl_data54_0;
  wire [31:0]pl_data55_0;
  wire [31:0]pl_data56_0;
  wire [31:0]pl_data57_0;
  wire [31:0]pl_data58_0;
  wire [31:0]pl_data59_0;
  wire [31:0]pl_data5_0;
  wire [31:0]pl_data60_0;
  wire [31:0]pl_data61_0;
  wire [31:0]pl_data62_0;
  wire [31:0]pl_data63_0;
  wire [31:0]pl_data6_0;
  wire [31:0]pl_data7_0;
  wire [31:0]pl_data8_0;
  wire [31:0]pl_data9_0;
  wire pl_rst_n;
  wire [31:0]ps_data0_0;
  wire [31:0]ps_data10_0;
  wire [31:0]ps_data11_0;
  wire [31:0]ps_data12_0;
  wire [31:0]ps_data13_0;
  wire [31:0]ps_data14_0;
  wire [31:0]ps_data15_0;
  wire [31:0]ps_data16_0;
  wire [31:0]ps_data17_0;
  wire [31:0]ps_data18_0;
  wire [31:0]ps_data19_0;
  wire [31:0]ps_data1_0;
  wire [31:0]ps_data20_0;
  wire [31:0]ps_data21_0;
  wire [31:0]ps_data22_0;
  wire [31:0]ps_data23_0;
  wire [31:0]ps_data24_0;
  wire [31:0]ps_data25_0;
  wire [31:0]ps_data26_0;
  wire [31:0]ps_data27_0;
  wire [31:0]ps_data28_0;
  wire [31:0]ps_data29_0;
  wire [31:0]ps_data2_0;
  wire [31:0]ps_data30_0;
  wire [31:0]ps_data31_0;
  wire [31:0]ps_data32_0;
  wire [31:0]ps_data33_0;
  wire [31:0]ps_data34_0;
  wire [31:0]ps_data35_0;
  wire [31:0]ps_data36_0;
  wire [31:0]ps_data37_0;
  wire [31:0]ps_data38_0;
  wire [31:0]ps_data39_0;
  wire [31:0]ps_data3_0;
  wire [31:0]ps_data40_0;
  wire [31:0]ps_data41_0;
  wire [31:0]ps_data42_0;
  wire [31:0]ps_data43_0;
  wire [31:0]ps_data44_0;
  wire [31:0]ps_data45_0;
  wire [31:0]ps_data46_0;
  wire [31:0]ps_data47_0;
  wire [31:0]ps_data48_0;
  wire [31:0]ps_data49_0;
  wire [31:0]ps_data4_0;
  wire [31:0]ps_data50_0;
  wire [31:0]ps_data51_0;
  wire [31:0]ps_data52_0;
  wire [31:0]ps_data53_0;
  wire [31:0]ps_data54_0;
  wire [31:0]ps_data55_0;
  wire [31:0]ps_data56_0;
  wire [31:0]ps_data57_0;
  wire [31:0]ps_data58_0;
  wire [31:0]ps_data59_0;
  wire [31:0]ps_data5_0;
  wire [31:0]ps_data60_0;
  wire [31:0]ps_data61_0;
  wire [31:0]ps_data62_0;
  wire [31:0]ps_data63_0;
  wire [31:0]ps_data6_0;
  wire [31:0]ps_data7_0;
  wire [31:0]ps_data8_0;
  wire [31:0]ps_data9_0;

  system system_i
       (.BRAM_PORTB_0_addr(BRAM_PORTB_0_addr),
        .BRAM_PORTB_0_clk(BRAM_PORTB_0_clk),
        .BRAM_PORTB_0_din(BRAM_PORTB_0_din),
        .BRAM_PORTB_0_dout(BRAM_PORTB_0_dout),
        .BRAM_PORTB_0_en(BRAM_PORTB_0_en),
        .BRAM_PORTB_0_rst(BRAM_PORTB_0_rst),
        .BRAM_PORTB_0_we(BRAM_PORTB_0_we),
        .DDR_addr(DDR_addr),
        .DDR_ba(DDR_ba),
        .DDR_cas_n(DDR_cas_n),
        .DDR_ck_n(DDR_ck_n),
        .DDR_ck_p(DDR_ck_p),
        .DDR_cke(DDR_cke),
        .DDR_cs_n(DDR_cs_n),
        .DDR_dm(DDR_dm),
        .DDR_dq(DDR_dq),
        .DDR_dqs_n(DDR_dqs_n),
        .DDR_dqs_p(DDR_dqs_p),
        .DDR_odt(DDR_odt),
        .DDR_ras_n(DDR_ras_n),
        .DDR_reset_n(DDR_reset_n),
        .DDR_we_n(DDR_we_n),
        .FIXED_IO_ddr_vrn(FIXED_IO_ddr_vrn),
        .FIXED_IO_ddr_vrp(FIXED_IO_ddr_vrp),
        .FIXED_IO_mio(FIXED_IO_mio),
        .FIXED_IO_ps_clk(FIXED_IO_ps_clk),
        .FIXED_IO_ps_porb(FIXED_IO_ps_porb),
        .FIXED_IO_ps_srstb(FIXED_IO_ps_srstb),
        .UART_0_rxd(UART_0_rxd),
        .UART_0_txd(UART_0_txd),
        .UART_1_rxd(UART_1_rxd),
        .UART_1_txd(UART_1_txd),
        .pl_clk_100m(pl_clk_100m),
        .pl_data0_0(pl_data0_0),
        .pl_data10_0(pl_data10_0),
        .pl_data11_0(pl_data11_0),
        .pl_data12_0(pl_data12_0),
        .pl_data13_0(pl_data13_0),
        .pl_data14_0(pl_data14_0),
        .pl_data15_0(pl_data15_0),
        .pl_data16_0(pl_data16_0),
        .pl_data17_0(pl_data17_0),
        .pl_data18_0(pl_data18_0),
        .pl_data19_0(pl_data19_0),
        .pl_data1_0(pl_data1_0),
        .pl_data20_0(pl_data20_0),
        .pl_data21_0(pl_data21_0),
        .pl_data22_0(pl_data22_0),
        .pl_data23_0(pl_data23_0),
        .pl_data24_0(pl_data24_0),
        .pl_data25_0(pl_data25_0),
        .pl_data26_0(pl_data26_0),
        .pl_data27_0(pl_data27_0),
        .pl_data28_0(pl_data28_0),
        .pl_data29_0(pl_data29_0),
        .pl_data2_0(pl_data2_0),
        .pl_data30_0(pl_data30_0),
        .pl_data31_0(pl_data31_0),
        .pl_data32_0(pl_data32_0),
        .pl_data33_0(pl_data33_0),
        .pl_data34_0(pl_data34_0),
        .pl_data35_0(pl_data35_0),
        .pl_data36_0(pl_data36_0),
        .pl_data37_0(pl_data37_0),
        .pl_data38_0(pl_data38_0),
        .pl_data39_0(pl_data39_0),
        .pl_data3_0(pl_data3_0),
        .pl_data40_0(pl_data40_0),
        .pl_data41_0(pl_data41_0),
        .pl_data42_0(pl_data42_0),
        .pl_data43_0(pl_data43_0),
        .pl_data44_0(pl_data44_0),
        .pl_data45_0(pl_data45_0),
        .pl_data46_0(pl_data46_0),
        .pl_data47_0(pl_data47_0),
        .pl_data48_0(pl_data48_0),
        .pl_data49_0(pl_data49_0),
        .pl_data4_0(pl_data4_0),
        .pl_data50_0(pl_data50_0),
        .pl_data51_0(pl_data51_0),
        .pl_data52_0(pl_data52_0),
        .pl_data53_0(pl_data53_0),
        .pl_data54_0(pl_data54_0),
        .pl_data55_0(pl_data55_0),
        .pl_data56_0(pl_data56_0),
        .pl_data57_0(pl_data57_0),
        .pl_data58_0(pl_data58_0),
        .pl_data59_0(pl_data59_0),
        .pl_data5_0(pl_data5_0),
        .pl_data60_0(pl_data60_0),
        .pl_data61_0(pl_data61_0),
        .pl_data62_0(pl_data62_0),
        .pl_data63_0(pl_data63_0),
        .pl_data6_0(pl_data6_0),
        .pl_data7_0(pl_data7_0),
        .pl_data8_0(pl_data8_0),
        .pl_data9_0(pl_data9_0),
        .pl_rst_n(pl_rst_n),
        .ps_data0_0(ps_data0_0),
        .ps_data10_0(ps_data10_0),
        .ps_data11_0(ps_data11_0),
        .ps_data12_0(ps_data12_0),
        .ps_data13_0(ps_data13_0),
        .ps_data14_0(ps_data14_0),
        .ps_data15_0(ps_data15_0),
        .ps_data16_0(ps_data16_0),
        .ps_data17_0(ps_data17_0),
        .ps_data18_0(ps_data18_0),
        .ps_data19_0(ps_data19_0),
        .ps_data1_0(ps_data1_0),
        .ps_data20_0(ps_data20_0),
        .ps_data21_0(ps_data21_0),
        .ps_data22_0(ps_data22_0),
        .ps_data23_0(ps_data23_0),
        .ps_data24_0(ps_data24_0),
        .ps_data25_0(ps_data25_0),
        .ps_data26_0(ps_data26_0),
        .ps_data27_0(ps_data27_0),
        .ps_data28_0(ps_data28_0),
        .ps_data29_0(ps_data29_0),
        .ps_data2_0(ps_data2_0),
        .ps_data30_0(ps_data30_0),
        .ps_data31_0(ps_data31_0),
        .ps_data32_0(ps_data32_0),
        .ps_data33_0(ps_data33_0),
        .ps_data34_0(ps_data34_0),
        .ps_data35_0(ps_data35_0),
        .ps_data36_0(ps_data36_0),
        .ps_data37_0(ps_data37_0),
        .ps_data38_0(ps_data38_0),
        .ps_data39_0(ps_data39_0),
        .ps_data3_0(ps_data3_0),
        .ps_data40_0(ps_data40_0),
        .ps_data41_0(ps_data41_0),
        .ps_data42_0(ps_data42_0),
        .ps_data43_0(ps_data43_0),
        .ps_data44_0(ps_data44_0),
        .ps_data45_0(ps_data45_0),
        .ps_data46_0(ps_data46_0),
        .ps_data47_0(ps_data47_0),
        .ps_data48_0(ps_data48_0),
        .ps_data49_0(ps_data49_0),
        .ps_data4_0(ps_data4_0),
        .ps_data50_0(ps_data50_0),
        .ps_data51_0(ps_data51_0),
        .ps_data52_0(ps_data52_0),
        .ps_data53_0(ps_data53_0),
        .ps_data54_0(ps_data54_0),
        .ps_data55_0(ps_data55_0),
        .ps_data56_0(ps_data56_0),
        .ps_data57_0(ps_data57_0),
        .ps_data58_0(ps_data58_0),
        .ps_data59_0(ps_data59_0),
        .ps_data5_0(ps_data5_0),
        .ps_data60_0(ps_data60_0),
        .ps_data61_0(ps_data61_0),
        .ps_data62_0(ps_data62_0),
        .ps_data63_0(ps_data63_0),
        .ps_data6_0(ps_data6_0),
        .ps_data7_0(ps_data7_0),
        .ps_data8_0(ps_data8_0),
        .ps_data9_0(ps_data9_0));
endmodule
