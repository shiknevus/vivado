module protect_ctrl(
    input                               clk_100m                   ,
    input                               rst_n                      ,
	input              [   3:0]         mode_sel                   ,//0：内触发多脉冲模式  1：内触发直流pwm模式  2：内触发多脉冲pwm模式	3：点动模式	4：外触发脉冲模式
	//硬件接口
    input                               i_enable                   ,//使能/关断信号-z	0有光
    input                               i_bleed_fb                 ,//泄放反馈（IN）	0有光
    output reg                          o_reset                    ,//复位 				0发光
    input                               i_fault_rst                ,//故障复位-z		0有光
    output                              o_oc_detec                 ,//过流功能检测		0发光
    output                              o_state_back               ,//状态回令-z		0发光
    output                              o_backup1                  ,//备份1（OUT）		0发光
    output reg                          o_fault                    ,//故障信号-z		0发光
    (* mark_debug = "true" *)output reg                          o_bleed_ctrl               ,//泄放控制（OUT）	1发光	给他换成放电指示
    input                               i_backup1_z                ,//备份1入-z			0有光
    output                              o_backup1_out_z            ,//备份1（OUT）-z	0发光
    output                              o_plc_en                   ,//PLC使能			0使能
    input                               i_plc_state_fb             ,//PLC状态反馈		1正常
    input                               i_total_fault              ,//总故障			0有光
    input                               i_fire_fault               ,//打火故障			0有光
    input                               i_ov_fault                 ,//过压故障			0有光
    input                               i_oc_fault                 ,//过流故障			0有光
    input                               i_backup1                  ,//备份1（IN）		0有光
    input                               i_discharge_rod_fault      ,//放电棒故障（IN）	0有光
	//上位机交互
    input                               oc_detec_cmd               ,//过流功能检测
    input                               fault_clr_cmd              ,//故障清除
    input                               bleed_ctrl_cmd             ,//泄放控制
    input                               ps_psm_en                  ,
    input                               sync_flag                  ,

    output reg                          plc_state_fb               ,
    output reg                          discharge_rod_fault        ,
    output reg                          total_fault                ,
    output reg                          bleed_fb                   ,
    output reg                          fire_fault                 ,
    output reg                          pl_psm_en                  ,
	
	output reg                          ov_fault              	   ,
    output reg                          oc_fault        		   ,

	//放电指示
	input        [  31:0]				target_voltage				,
	(* mark_debug = "true" *)input        [  15:0]				adc_ch0_vol							

	//
);

wire 			ext_fault_rst;							//外部复位故障

ext_rst ext_rst_inst(
    .clk_100m                         		(clk_100m                 	 	),
    .rst_n                             		(rst_n                     		),
    .i_fault_rst                          	(i_fault_rst                  	),
    .i_total_fault                         	(i_total_fault                 	),
    .fault_clr_cmd                         	(fault_clr_cmd                 	),

    .ext_fault_rst                  		(ext_fault_rst         		 	) 
);


//------------------------------ 故障锁存 ------------------------------
reg [15:0] cnt1_1us;
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        plc_state_fb <= 1;
        cnt1_1us <= 0;
    end
    else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
        plc_state_fb <= 1;
        cnt1_1us <= 0;
    end
	else if (!i_plc_state_fb) begin
		if (cnt1_1us >= 2000) begin
			plc_state_fb <= 0;
			cnt1_1us <= cnt1_1us;
		end
		else begin
			cnt1_1us <= cnt1_1us + 1;
		end
	end
	else begin
		plc_state_fb <= 1;
		cnt1_1us <= 0;
	end
end

reg [7:0] cnt2_500ns;
reg       total_fault_fb;
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        total_fault_fb <= 0;
        cnt2_500ns <= 0;
    end
    else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
        total_fault_fb <= 0;
        cnt2_500ns <= 0;
    end
	else if (i_total_fault) begin
		if (cnt2_500ns >= 50) begin
			total_fault_fb <= 1;
			cnt2_500ns <= cnt2_500ns;
		end
		else begin
			cnt2_500ns <= cnt2_500ns + 1;
		end
	end
	else begin
		total_fault_fb <= 0;
		cnt2_500ns <= 0;
	end
end

reg [7:0] cnt3_500ns;
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        ov_fault <= 0;
        cnt3_500ns <= 0;
    end
    else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
        ov_fault <= 0;
        cnt3_500ns <= 0;
    end
	else if (i_ov_fault) begin
		if (cnt3_500ns >= 50) begin
			ov_fault <= 1;
			cnt3_500ns <= cnt3_500ns;
		end
		else begin
			cnt3_500ns <= cnt3_500ns + 1;
		end
	end
	else begin
		ov_fault <= 0;
		cnt3_500ns <= 0;
	end
end

reg [7:0] cnt4_500ns;
always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        oc_fault <= 0;
        cnt4_500ns <= 0;
    end
    else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
        oc_fault <= 0;
        cnt4_500ns <= 0;
    end
	else if (i_oc_fault) begin
		if (cnt4_500ns >= 50) begin
			oc_fault <= 1;
			cnt4_500ns <= cnt4_500ns;
		end
		else begin
			cnt4_500ns <= cnt4_500ns + 1;
		end
	end
	else begin
		oc_fault <= 0;
		cnt4_500ns <= 0;
	end
end

reg  	[31:0]	cnt5_1ms;
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		discharge_rod_fault <= 0;
		cnt5_1ms <= 0;
	end
	else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
		discharge_rod_fault <= 0;
	end
	else if (i_discharge_rod_fault) begin
		if (cnt5_1ms >= 100_000) begin
			discharge_rod_fault <= 1;
			cnt5_1ms <= cnt5_1ms;
		end
		else begin
			cnt5_1ms <= cnt5_1ms + 1;
		end
	end
	else begin
		discharge_rod_fault <= 0;
		cnt5_1ms <= 0;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		total_fault <= 0;
	end
	else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
		total_fault <= 0;
	end
	else if (total_fault_fb) begin
		total_fault <= 1;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		bleed_fb <= 0;
	end
	else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
		bleed_fb <= 0;
	end
	else if (i_bleed_fb) begin
		bleed_fb <= 1;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		fire_fault <= 0;
	end
	else if (!ps_psm_en && (ext_fault_rst || fault_clr_cmd)) begin
		fire_fault <= 0;
	end
	else if (i_fire_fault) begin
		fire_fault <= 1;
	end
end


//--------------------------------------------------------------------
assign	o_oc_detec = oc_detec_cmd; //过流功能检测
assign	o_state_back = o_fault; //状态回令

assign	o_backup1 = sync_flag;

//复位
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		o_reset <= 1;
	end
	else begin
		o_reset <= fault_clr_cmd || ext_fault_rst;
	end
end

//输出故障  系统总故障
always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		o_fault <= 1;	//正常
	end
	else if (ov_fault || oc_fault|| !plc_state_fb || discharge_rod_fault || total_fault) begin
		o_fault <= 0;	//故障
	end
	else begin
		o_fault <= 1;	//正常
	end
end


//------------------------------ i_enable 去抖 ------------------------------
reg [3:0] enable_cnt;      // 计数器 0~10，需 4bit
reg       i_enable_r;      // 同步寄存器（消除亚稳态）
reg       i_enable_d;      // 去抖后的 enable 信号

always @(posedge clk_100m or negedge rst_n) begin
	if (!rst_n) begin
		pl_psm_en <= 0;
	end
	else if (o_fault && (mode_sel != 4)) begin
		pl_psm_en <= 1;
	end
	else if (o_fault && (!i_enable_d) && (mode_sel == 4)) begin
		pl_psm_en <= 1;
	end
	else begin
		pl_psm_en <= 0;
	end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        i_enable_r <= 1'b0;
        i_enable_d <= 1'b0;
        enable_cnt <= 4'd0;
    end
    else begin
        i_enable_r <= i_enable;                  // 先同步一拍
        
        if (i_enable_r == i_enable_d) begin
            enable_cnt <= 4'd0;                  // 值稳定，清零计数
        end
        else begin
            if (enable_cnt >= 4'd9) begin        // 已连续 10 个周期不一致 (0~9)
                i_enable_d <= i_enable_r;        // 更新去抖输出
                enable_cnt <= 4'd0;
            end
            else begin
                enable_cnt <= enable_cnt + 1'b1; // 继续计数
            end
        end
    end
end

// 目标值长期保持稳定，直接取一半
(* mark_debug = "true" *) wire [31:0] target_half_scaled_q;
(* mark_debug = "true" *) wire [31:0] target_half_scaled_q1;

assign target_half_scaled_q  = target_voltage >> 1;
assign target_half_scaled_q1 = target_half_scaled_q >> 1;

    // ADC * 21 = ADC * (16 + 4 + 1)
    reg [31:0] adc_p16_q;
    reg [31:0] adc_p4_q;
    reg [31:0] adc_p1_q;

    reg [31:0] adc_sum_a_q;
    reg [31:0] adc_p1_d_q;
    reg [31:0] adc_sum_q;
    (* mark_debug = "true" *)reg [31:0] adc_scaled_q;

    // ADC 换算流水线
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            adc_p16_q    <= 32'd0;
            adc_p4_q     <= 32'd0;
            adc_p1_q     <= 32'd0;
            adc_sum_a_q  <= 32'd0;
            adc_p1_d_q   <= 32'd0;
            adc_sum_q    <= 32'd0;
            adc_scaled_q <= 32'd0;
        end else begin
            // 第一级：生成 16 倍、4 倍、1 倍
            adc_p16_q <= {16'd0, adc_ch0_vol} << 4;
            adc_p4_q  <= {16'd0, adc_ch0_vol} << 2;
            adc_p1_q  <= {16'd0, adc_ch0_vol};

            // 第二级：16 倍 + 4 倍
            adc_sum_a_q <= adc_p16_q + adc_p4_q;
            adc_p1_d_q  <= adc_p1_q;

            // 第三级：得到 ADC * 21
            adc_sum_q <= adc_sum_a_q + adc_p1_d_q;

            // 第四级：加上校订偏置 512
            adc_scaled_q <= adc_sum_q + 32'd512;
        end
    end

    // 比较输出
    always @(posedge clk_100m or negedge rst_n) begin
        if (!rst_n) begin
            o_bleed_ctrl <= 1'b0;
        end 
		else begin
            if(o_bleed_ctrl == 1'b0) begin
                if (adc_scaled_q >= target_half_scaled_q)
                    o_bleed_ctrl <= 1'b1;
                else
                    o_bleed_ctrl <= 1'b0;
            end
            else if (adc_scaled_q >= target_half_scaled_q1) begin
                o_bleed_ctrl <= 1'b1;
            end
            else begin
                o_bleed_ctrl <= 1'b0;
            end
        end
    end

endmodule
