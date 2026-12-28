module pwm_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
	input                               pwm_en                     ,
	input                               sync_flag                  ,//触发信号，单bit脉冲
	input              [  63:0]         pulse_delay                ,//延时，单位10ns
    input              [  63:0]         pluse_width                ,//脉宽，单位10ns
    
    output reg                          pwm_out                     
);

reg                    [  63:0]         pluse_width_d              ;
reg                    [  63:0]         pulse_delay_d              ;
reg                                     sync_flag_d                ;
reg                                     pwm_en_d                   ;
reg                    [  63:0]         timer                      ;
reg                    [   3:0]         pwm_state                  ;
reg                    [  63:0]         width_cnt                  ;  // 独立的脉宽计数器

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pluse_width_d <= 0;
        pulse_delay_d <= 0;
        sync_flag_d <= 0;
        pwm_en_d <= 0;
    end
    else begin
        pluse_width_d <= pluse_width;
        pulse_delay_d <= pulse_delay;
        sync_flag_d <= sync_flag;
        pwm_en_d <= pwm_en;
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        pwm_out <= 0;
        pwm_state <= 0;
        timer <= 0;
        width_cnt <= 0;
    end
    else if (pwm_en_d) begin
        case (pwm_state)
            0 : begin
                pwm_out <= 0;
                width_cnt <= 0;
                if (sync_flag_d) begin
                    pwm_state <= 1;
                    timer <= 0;
                end
            end

            1 : begin
                pwm_out <= 0;
                width_cnt <= 0;
                if (sync_flag_d) begin
                    timer <= 0;
                end
                else if (pulse_delay_d == 0) begin
                    pwm_state <= 2;
                end
                else if (timer >= pulse_delay_d - 1) begin
                    pwm_state <= 2;
                    timer <= 0;
                end
                else begin
                    timer <= timer + 1;
                end
            end

            2 : begin
                if (sync_flag_d) begin
                    pwm_state <= 1;
                    timer <= 0;
                    width_cnt <= 0;
                    pwm_out <= 0;
                end
                else if (pluse_width_d == 0) begin
                    pwm_state <= 0;
                    pwm_out <= 0;
                end
                else if (width_cnt < pluse_width_d) begin
                    width_cnt <= width_cnt + 1;
                    pwm_out <= 1;
                end
                else begin
                    width_cnt <= 0;
                    pwm_state <= 0;
                    pwm_out <= 0;
                end
            end
            
            default : begin
                pwm_state <= 0;
                timer <= 0;
                width_cnt <= 0;
                pwm_out <= 0;
            end
        endcase
    end
    else begin
        pwm_out <= 0;
        pwm_state <= 0;
        timer <= 0;
        width_cnt <= 0;
    end
end

endmodule