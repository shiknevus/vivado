//仿真通过	2025.12.27	luhaiyang
/**
    根据输入的商和余数计算高低电平时间
    计数高低电平时间控制输出个数
    rotate_ctrl模块根据个数进行轮询打开电源模块
 */
module psm_pwm (
    input                               clk_100m                   ,
    input                               rst_n                      ,
	input								sync_flag					,
	input				[3:0]			mode_sel					,
    input                               rotate_enable              ,
    input              [  31:0]         quotient                   ,//商
    input              [  15:0]         remainder                  ,//余数
    input              [  131:0]         pwr_map                    ,
    input              [  15:0]         main_pwr_num               ,
	//pwm调压分辨率8V，最快10ns调节
	input				[31:0]			pwm_clcle_data				,//默认值1，对应轮询频率1M, 轮询频率f=1_000_000 / data
    
    output             [   7:0]         skip_idx                   ,
    output                              rotate_done                ,
    output             [  131:0]         rotate_switch_states        
);

//------------------------- 输入信号打拍 -----------------------------
reg                    [  31:0]         quotient_r                 ;
reg                    [  15:0]         remainder_r                ;
reg                    [  15:0]         main_pwr_num_r             ;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        quotient_r <= 0;
        remainder_r <= 0;
        main_pwr_num_r <= 0;
    end
    else begin
        quotient_r <= quotient ;
        remainder_r <= remainder ;
        main_pwr_num_r <= main_pwr_num;
    end
end


//------------------------- main code -----------------------------

reg                    [  31:0]         phase_counter              ;
reg                                     current_phase              ;
reg                    [  31:0]         high_phase_cycles          ;
reg                    [  31:0]         low_phase_cycles           ;
reg                    [   7:0]         int_modules                ;
reg                    [  15:0]         remainder_voltage          ;
reg                    [   7:0]         current_target_modules     ;
reg                                     cycle_end                  ;
wire		[47:0]		high_phase_cycles_t;
wire		[47:0]		full_phase_cycles_t;

    
//step 1 : 寄存整数和余数
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        int_modules <= 0;
        remainder_voltage <= 0;
    end
    else if (int_modules >= main_pwr_num_r) begin
        int_modules <= main_pwr_num_r[7:0];
        remainder_voltage <= 0;
    end
    else begin
        int_modules <= quotient_r[7:0];
        remainder_voltage <= remainder_r;
    end
end

//step 2 : 计算高低电平周期数
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        high_phase_cycles <= 0;
        low_phase_cycles <= 100;
    end
    else if (pwm_clcle_data) begin
        high_phase_cycles <= high_phase_cycles_t[31:0];
        low_phase_cycles <= full_phase_cycles_t[31:0] - high_phase_cycles_t[31:0];
    end
    else begin
        high_phase_cycles <= high_phase_cycles;
        low_phase_cycles <= low_phase_cycles;
    end
end


//step 3 : 周期内，pwm计数器，判断开启数量
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        current_phase <= 1'b0;
        phase_counter <= 0;
        current_target_modules <= 0;                                //当前开启目标模块数量
    end
	else if (rotate_enable && (mode_sel == 1 || mode_sel == 2)) begin
		if (remainder_voltage) begin                                //有余数
    	    phase_counter <= 0;
    	    case (current_phase)
    	        0 : begin                                           //低电平
    	            current_target_modules <= int_modules;
    	            if ((low_phase_cycles == 0) || (phase_counter >= low_phase_cycles - 1)) begin
    	                current_phase <= 1'b1;
    	            end
    	            else begin
    	                phase_counter <= phase_counter + 1;
    	            end
    	        end

    	        1: begin                                            //高电平
    	            current_target_modules <= (int_modules >= main_pwr_num_r) ? main_pwr_num_r : int_modules + 1;
    	            if ((high_phase_cycles == 0) || phase_counter >= high_phase_cycles - 1) begin
    	                current_phase <= 1'b0;
    	            end
    	            else begin
    	                phase_counter <= phase_counter + 1;
    	            end
    	        end
    	        default: ;
    	    endcase
    	end
    	else if (!remainder_voltage) begin
    	    current_target_modules <= int_modules;
    	    if (phase_counter >= full_phase_cycles_t[31:0] - 1) begin
    	        phase_counter <= 0;
    	    end
    	    else begin
    	        phase_counter <= phase_counter + 1;
    	    end
    	end
    	else begin
    	    current_phase <= current_phase;
    	    phase_counter <= phase_counter;
    	    current_target_modules <= current_target_modules;
    	end
	end
    else begin
        current_phase <= 0;
        phase_counter <= 0;
        current_target_modules <= 0;
    end
end


//step 4 : 周期结束判断
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        cycle_end <= 1'b0;                                          //周期结束指示
    end
	else if (rotate_enable && (mode_sel == 1 || mode_sel == 2)) begin
		if (high_phase_cycles && current_phase && phase_counter >= high_phase_cycles - 1) begin//有余数周期结束
    	    cycle_end <= 1'b1;
    	end
    	else if (!high_phase_cycles && phase_counter >= full_phase_cycles_t[31:0] - 1) begin//无余数周期结束
    	    cycle_end <= 1'b1;
    	end
    	else begin
    	    cycle_end <= 1'b0;
    	end
	end
    else begin
		cycle_end <= 1'b0;
	end
end



rotate_ctrl rotate_ctrl_ctrl(
    .clk_100m                          (clk_100m                  ),
    .rst_n                             (rst_n                     ),
	.sync_flag							(sync_flag),
	.mode_sel			(mode_sel),
    .cycle_end                         (cycle_end                 ),
    .rotate_enable                     (rotate_enable             ),
    .pwr_map                           (pwr_map                   ),
    .main_pwr_num                      (main_pwr_num              ),
    .current_target_modules            (current_target_modules    ),

    .skip_idx                          (skip_idx                  ),
    .rotate_done                       (rotate_done               ),
    .rotate_switch_states              (rotate_switch_states      ) 
    );

a32_b16_multiplier pwm_high_calc (
  .CLK(clk_100m),    // input wire CLK
  .A(pwm_clcle_data),        // input wire [31 : 0] A
  .B(remainder_voltage >> 3),        // input wire [15 : 0] B
  .SCLR(~rst_n),  // input wire SCLR
  .P(high_phase_cycles_t)        // output wire [47 : 0] P
);

a32_b16_multiplier pwm_full_calc (
  .CLK(clk_100m),    // input wire CLK
  .A(pwm_clcle_data),        // input wire [31 : 0] A
  .B(100),        // input wire [15 : 0] B
  .SCLR(~rst_n),  // input wire SCLR
  .P(full_phase_cycles_t)        // output wire [47 : 0] P
);

endmodule

