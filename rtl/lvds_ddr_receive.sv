`timescale 1ns / 1ps

module lvds_ddr_receive #(
	parameter IDELAY_VALUE = 8
)(
    input           clk_lvds,      
    input           rst_n,         
    input           lvds_p,        
    input           lvds_n,        

    output reg [63:0] lvds_data     // 并行数据输出（64bit）
);

// localparam IDELAY_VALUE = 8;   // 8=0.625ns，固定路径延迟0.6ns，一共1.25ns=1/4clk@200MHz


wire        lvds_data_serial_raw;  
wire        lvds_data_serial_dly;  
wire [1:0]  lvds_data_pair;        


IBUFDS #(
    .IOSTANDARD("LVDS")    
) ibufds_inst (
    .I  (lvds_p),
    .IB (lvds_n),
    .O  (lvds_data_serial_raw)
);

IDELAYE2 #(
    .IDELAY_TYPE("FIXED"),              // 固定延迟模式（编译时确定，运行时不变）
    .IDELAY_VALUE(IDELAY_VALUE),        // 延迟抽头数（0-31）
    .DELAY_SRC("IDATAIN"),              // 延迟源：来自引脚的信号（IDATAIN）
    .REFCLK_FREQUENCY(200.0),           // 参考时钟频率（MHz），必须与 IDELAYCTRL 的 REFCLK 一致
    .HIGH_PERFORMANCE_MODE("TRUE"),     // 高性能模式：降低抖动，轻微增加功耗
    .SIGNAL_PATTERN("DATA"),            // 信号类型：数据（非时钟）
    .CINVCTRL_SEL("FALSE"),             // 不反转时钟
    .PIPE_SEL("FALSE")                  // 不使用管道模式
) u_idelay_data (
    .DATAOUT    (lvds_data_serial_dly), // 输出：延迟后的数据
    .DATAIN     (1'b0),                 // 未使用（DELAY_SRC = IDATAIN 时无效）
    .IDATAIN    (lvds_data_serial_raw), // 输入：原始串行数据（来自 IBUFDS）
    .C          (1'b0),                 // 时钟输入（FIXED 模式不需要）
    .CE         (1'b0),                 // 使能（FIXED 模式不需要）
    .INC        (1'b0),                 // 递增/递减（FIXED 模式不需要）
    .LD         (1'b0),                 // 加载信号（FIXED 模式不需要）
    .LDPIPEEN   (1'b0),                 // 管道加载使能（不需要）
    .REGRST     (~rst_n),               // 复位（高有效）
    .CNTVALUEIN (5'd0),                 // 动态延迟值输入（未使用）
    .CNTVALUEOUT(),                     // 当前延迟值输出（未使用）
    .CINVCTRL   (1'b0)                  // 时钟反转控制（未使用）
);

IDDR #(
    .DDR_CLK_EDGE("SAME_EDGE")      // 同边沿输出模式
) iddr_inst (
    .Q1 (lvds_data_pair[0]),        // 上升沿采样的数据
    .Q2 (lvds_data_pair[1]),        // 下降沿采样的数据
    .C  (clk_lvds),                 // 随路时钟
    .CE (1'b1),                     // 时钟使能（一直使能）
    .D  (lvds_data_serial_dly),     // 延迟后的串行数据（关键！）
    .R  (~rst_n),                   // 复位（高有效）
    .S  (1'b0)                      // 置位（不使用）
);

always @(posedge clk_lvds or negedge rst_n) begin
    if (!rst_n) begin
        lvds_data <= 64'd0;
    end 
    else begin
        // 左移 2bit，新数据放在低位
        lvds_data <= {lvds_data[61:0], lvds_data_pair};
    end
end

endmodule