module debug_mode_ctrl(
    input               clk_100m,
    input               rst_n,
    input   [3:0]       mode_sel,
    input               sync_flag,
    input   [31:0]      bram_data [0:199],

    output  [131:0]     debug_pwr_switch
);

reg     sync_flag_r0;
reg     sync_flag_r1;
wire    sync_flag_pos;

wire [131:0] debug_pwr_en;
wire    [131:0] debug_pwr_switch_w;

assign debug_pwr_switch = (mode_sel == 4'd5) ? debug_pwr_switch_w : {132{1'b0}};

assign debug_pwr_en = {
    bram_data[4][3:0],
    bram_data[3],
    bram_data[2],
    bram_data[1],
    bram_data[0]
};

assign sync_flag_pos = sync_flag_r0 && !sync_flag_r1;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        sync_flag_r0 <= 1'b0;
        sync_flag_r1 <= 1'b0;
    end else begin
        sync_flag_r0 <= sync_flag;
        sync_flag_r1 <= sync_flag_r0;
    end
end

genvar i;

generate
    for (i = 0; i < 132; i = i + 1) begin : GEN_DEBUG_PWR_CTRL

        localparam [31:0] DELAY_REG = 5 + i;

        wire [63:0] pulse_delay;

        assign pulse_delay = {32'd0, bram_data[DELAY_REG]};

        pwm_ctrl_1 debug_pwr_ctrl (
            .clk_100m    (clk_100m),
            .rst_n       (rst_n),
            .pluse_width ({64{1'b1}}),
            .pulse_delay (pulse_delay),
            .sync_flag   (sync_flag_pos),
            .pwm_en      (sync_flag && debug_pwr_en[i]),
            .pwm_out     (debug_pwr_switch_w[i])
        );

    end
endgenerate


endmodule