`timescale 1ns/1ps
module y044_a5 (
    input wire clk_100, input wire reset_n,
    input wire [45:0] ap3_rx_n,ap4_rx_n,ap5_rx_n,ap6_rx_n,
    output wire lan2_clk,output wire [2:0] lan2_d
);
    wire rst_n;
    reset_sync u_reset (
        .clk(clk_100), .arst_n(reset_n), .rst_n(rst_n)
    );
    wire [167:0] loss;
    // Only XS1..42 belong to PSM modules. 1 = no light.
    levels_sync #(.W(168),.INIT({168{1'b1}})) u_psm (
        .clk(clk_100), .rst_n(rst_n),
        .pins({ap6_rx_n[41:0],ap5_rx_n[41:0],ap4_rx_n[41:0],ap3_rx_n[41:0]}), .levels(loss)
    );
    a5_feedback u_feedback (
        .clk(clk_100), .rst_n(rst_n), .loss(loss), .link_clk(lan2_clk), .link_d(lan2_d)
    );
endmodule
