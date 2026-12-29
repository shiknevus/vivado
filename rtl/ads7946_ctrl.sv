`timescale 1ns / 1ps

module ads7946_ctrl(
    input                           clk_100m            ,  // 100MHz系统时钟
    input                           clk_160m             ,  // 80MHz SPI时钟
    input                           rst_n               ,  // 异步复位，低有效
    input                           spi_miso            ,  // SPI从设备输出
    output                          spi_cs_n            ,  // SPI片选，低有效
    output                          spi_sclk            ,  // SPI时钟，40MHz
    output                          spi_mosi            ,  // SPI主设备输出，通道选择
	
	output		[15:0]				adc_value_ch0		,
	output							adc_value_ch0_valid,
	output		[15:0]				adc_value_ch1,
	output							adc_value_ch1_valid		

);

wire                        adc_data_valid      ;
wire       [  13:0]         adc_data        ;
wire                        adc_channel     ;


ads7946_drv ads7946_drv_inst(
    // 系统接口
    .clk_160m                   (clk_160m  ),// 160MHz系统时钟
    .rst_n                      (rst_n     ),// 复位信号，低电平有效
    .enable                     (1    ),// 使能连续转换，高电平有效
    
    // ADS7946硬件接口
    .ch_sel                     (spi_mosi),// 通道选择输出，连接到CH SEL引脚
    .cs_n                       (spi_cs_n),// 片选信号，低电平有效
    .sclk                       (spi_sclk),// 串行时钟，40MHz
    .sdo                        (spi_miso),// 串行数据输入，来自SDO引脚

    // 数据输出接口
    .data_valid                 (adc_data_valid      ),// 数据有效标志，每个转换完成输出一个脉冲
    .adc_data                   (adc_data        ),// 14位转换结果
    .adc_channel                (adc_channel     ) // 0：通道0   1：通道1
);

adc_data_calc adc_data_calc(
	.clk_100m	(clk_100m	),
	.clk_160m	(clk_160m	),
	.rst_n		(rst_n		),

	.adc_data_valid	(adc_data_valid	),
	.adc_channel	(adc_channel	)	,
	.adc_data		(adc_data		),

	.adc_value_ch0	(adc_value_ch0	),
	.adc_value_ch0_valid(adc_value_ch0_valid),
	.adc_value_ch1	(adc_value_ch1	),
	.adc_value_ch1_valid(adc_value_ch1_valid)
);


endmodule