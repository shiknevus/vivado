/*
 * @FilePath: \undefinedd:\workspace\project\zb_26_y006\zb_26_y006\zb_26_y006.srcs\sources_1\new\vi_monitor.sv
 * @Author: Lu Haiyang
 * @Date: 2026-04-20 16:13:40
 * @LastEditTime: 2026-08-01 12:45:38
 * @Description:
 */
`timescale 1ns / 1ps
module vi_monitor(
    input                               clk_100m                   ,
    input                               clk_160m                   ,
    input                               rst_n                      ,
    input                               pl_psm_en                  ,
    input                               ps_psm_en                  ,
    input                               sync_flag                  ,
    input              [  15:0]         dac_ch0_oc                 ,
    input              [  15:0]         dac_ch1_ov                 ,
    input              [   7:0]         window_size_cfg            ,// 滑动滤波窗口，最大64

    output                              iic_scl                    ,
    inout                               iic_sda                    ,
    input                               spi_miso                   ,
    output                              spi_cs_n                   ,
    output                              spi_sclk                   ,
    output                              spi_mosi                   ,
    (* mark_debug = "true" *)output             [  15:0]         adc_filted_ch0             ,
    output                              adc_filted_ch0_valid       ,
    output reg         [  15:0]         adc_ch0_vol                ,//电压采样
    output reg         [  15:0]         adc_ch1_curr                //电流采样
);

// ADC0
wire                   [  15:0]         adc_value_ch0              ;
wire                                    adc_value_ch0_valid        ;
wire                   [  15:0]         adc_value_ch1              ;
wire                                    adc_value_ch1_valid        ;
wire                   [  15:0]         adc_filted_ch1             ;
wire                                    adc_filted_ch1_valid       ;
// 锁存显示
(* mark_debug = "true" *)reg                                     updata_valid               ;
reg                                     sync_flag_r                ;


//----------------------------- 在下降沿锁住 -----------------------------
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        sync_flag_r <= 0;
    end
    else begin
        sync_flag_r <= sync_flag;
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        updata_valid <= 1;
    end
    else if (pl_psm_en && ps_psm_en) begin
        if (!sync_flag && sync_flag_r) begin
            updata_valid <= 1;
        end
        else begin
            updata_valid <= 0;
        end
    end
    else begin                                                      //关的时候实时更新
        updata_valid <= 1;
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        adc_ch0_vol <= 0;
        adc_ch1_curr <= 0;
    end
    else if (updata_valid) begin
        adc_ch0_vol <= adc_filted_ch0;
        adc_ch1_curr <= adc_filted_ch1;
    end
end



ads7946_0 ads7946_0_inst (
    .clk_100m                          (clk_100m                  ),// input wire clk_100m
    .clk_100m_rstn                     (rst_n                     ),// input wire clk_100m_rstn
    .clk_160m                          (clk_160m                  ),// input wire clk_160m
    .clk_160m_rstn                     (rst_n                     ),// input wire clk_160m_rstn
    .sdo                               (spi_miso                  ),// input wire sdo
    .cs_n                              (spi_cs_n                  ),// output wire cs_n
    .sclk                              (spi_sclk                  ),// output wire sclk
    .ch_sel                            (spi_mosi                  ),// output wire ch_sel
    .adc_data_ch0                      (                          ),// output wire [13 : 0] adc_data_ch0
    .adc_data_ch0_valid                (                          ),// output wire adc_data_ch0_valid
    .adc_data_ch1                      (                          ),// output wire [13 : 0] adc_data_ch1
    .adc_data_ch1_valid                (                          ),// output wire adc_data_ch1_valid
    .adc_value_ch0                     (adc_value_ch0             ),// output wire [15 : 0] adc_value_ch0
    .adc_value_ch0_valid               (adc_value_ch0_valid       ),// output wire adc_value_ch0_valid
    .adc_value_ch1                     (adc_value_ch1             ),// output wire [15 : 0] adc_value_ch1
    .adc_value_ch1_valid               (adc_value_ch1_valid       ) // output wire adc_value_ch1_valid
);



adc_value_filter adc_value_filter_inst0(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .window_size_cfg                   (window_size_cfg           ),// 滑动滤波窗口，最大64
    .adc_value_ch0                     (adc_value_ch0             ),
    .adc_value_ch0_valid               (adc_value_ch0_valid       ),
    .adc_value_ch1                     (adc_value_ch1             ),
    .adc_value_ch1_valid               (adc_value_ch1_valid       ),

    .adc_filted_ch0                    (adc_filted_ch0            ),
    .adc_filted_ch0_valid              (adc_filted_ch0_valid      ),
    .adc_filted_ch1                    (adc_filted_ch1            ),
    .adc_filted_ch1_valid              (adc_filted_ch1_valid      ) 
);


//---------------------DAC----------------------------
gp8403_drv gp8403_drv_inst(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
    .dac_ch0_oc                        (dac_ch0_oc                ),
    .dac_ch1_ov                        (dac_ch1_ov                ),

    .iic_scl                           (iic_scl                   ),
    .iic_sda                           (iic_sda                   ) 
);













endmodule