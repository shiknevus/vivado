/*
 * @FilePath: \undefinedd:\workspace\project\zb_26_y006\zb_26_y006\zb_26_y006.srcs\sources_1\new\adc_value_filter.sv
 * @Description: ADC value filter top module.
 *               Generate window_size_cfg_valid once at power-up
 *               and once whenever window_size_cfg changes.
 */
module adc_value_filter(
    input               clk_100m,
    input               rst_n,

    input  [7:0]        window_size_cfg,       // Filter window size, maximum 64

    input  [15:0]       adc_value_ch0,
    input               adc_value_ch0_valid,
    input  [15:0]       adc_value_ch1,
    input               adc_value_ch1_valid,

    output [15:0]       adc_filted_ch0,
    output              adc_filted_ch0_valid,
    output [15:0]       adc_filted_ch1,
    output              adc_filted_ch1_valid
);

    wire [15:0] adc_aver_ch0;
    wire        adc_aver_ch0_valid;
    wire [15:0] adc_aver_ch1;
    wire        adc_aver_ch1_valid;

    reg  [7:0]  window_size_cfg_d;
    reg         window_size_cfg_valid;
    reg         cfg_initialized;

    assign adc_filted_ch0       = adc_aver_ch0;
    assign adc_filted_ch0_valid = adc_aver_ch0_valid;
    assign adc_filted_ch1       = adc_aver_ch1;
    assign adc_filted_ch1_valid = adc_aver_ch1_valid;

    /*
     * Power-up:
     *   The first active clock after reset releases generates one valid pulse.
     *
     * Configuration change:
     *   A changed window_size_cfg generates one valid pulse.
     *
     * window_size_cfg needs to be synchronous to clk_100m and stable
     * while the configuration is being written.
     */
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            window_size_cfg_d     <= 8'd0;
            window_size_cfg_valid <= 1'b0;
            cfg_initialized       <= 1'b0;
        end
        else begin
            window_size_cfg_valid <= 1'b0;

            if ((!cfg_initialized) ||
                (window_size_cfg != window_size_cfg_d)) begin

                window_size_cfg_d     <= window_size_cfg;
                window_size_cfg_valid <= 1'b1;
                cfg_initialized       <= 1'b1;
            end
        end
    end

    moving_average moving_average_ch0_inst (
        .clk_100m              (clk_100m),
        .rst_n                 (rst_n),

        .window_size_cfg       (window_size_cfg),
        .window_size_cfg_valid (window_size_cfg_valid),

        .adc_value_ch0         (adc_value_ch0),
        .adc_value_ch0_valid   (adc_value_ch0_valid),
        .adc_value_ch1         (adc_value_ch1),
        .adc_value_ch1_valid   (adc_value_ch1_valid),

        .adc_aver_ch0          (adc_aver_ch0),
        .adc_aver_ch0_valid    (adc_aver_ch0_valid),
        .adc_aver_ch1          (adc_aver_ch1),
        .adc_aver_ch1_valid    (adc_aver_ch1_valid)
    );

endmodule