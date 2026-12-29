`timescale 1ns/1ps
module y044_a3 (
    input wire clk_200, input wire reset_n,
    input wire spi_miso,output wire spi_cs_n,spi_sclk,spi_ch_sel,spi_pden,
    output wire fiber_tx
);
    wire rst_n,valid;
    wire [13:0] raw_i,raw_v;
    reset_sync u_reset (
        .clk(clk_200), .arst_n(reset_n), .rst_n(rst_n)
    );
    ads7945_pair u_adc (
        .clk(clk_200), .rst_n(rst_n), .miso(spi_miso), .cs_n(spi_cs_n), .sclk(spi_sclk),
        .ch_sel(spi_ch_sel), .pden(spi_pden), .raw_i(raw_i), .raw_v(raw_v), .pair_valid(valid)
    );
    optical_tx u_tx (
        .clk(clk_200), .rst_n(rst_n), .pair_valid(valid), .raw_v(raw_v), .raw_i(raw_i),
        .serial(fiber_tx)
    );
endmodule
