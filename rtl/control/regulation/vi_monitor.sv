`timescale 1ns/1ps
// Calibration, independent protection paths and optional bounded slow trim.
// Q16 represents a fraction of 150 kV or 500 A. The protection path never
// uses the plateau averaging filter. No run-time divider in the loop.
module vi_monitor (
    input wire clk,rst_n,
    input wire [9:0] steps,
    input wire [9:0] ov_steps,
    input wire [8:0] oc_amps,
    input wire [3:0] uv_pct,
    input wire [5:0] arc_us,
    input wire [3:0] trim_steps,
    input wire [13:0] v_zero,
    input wire [13:0] i_zero,
    input wire [17:0] v_gain,
    input wire [17:0] i_gain,
    input wire [13:0] raw_v,raw_i, input wire adc_fresh,
    input wire running,plateau,uv_enable,
    output reg [15:0] v_q,i_q,
    output reg [9:0] regulated,
    output reg ov,oc,uv,
    output reg [15:0] peak_v,peak_i,
    output reg sample
);
    // ADS7945 is bipolar two's complement. Map it to increasing 0..16383.
    wire [13:0] vb={~raw_v[13],raw_v[12:0]};
    wire [13:0] ib={~raw_i[13],raw_i[12:0]};
    reg [13:0] vsub,isub;
    reg [31:0] vp,ip;
    reg [25:0] volts;
    reg [25:0] amps;
    reg [32:0] uv_lhs,uv_rhs;
    reg [16:0] uv_target;
    reg [4:0] pipe;
    // The ADC reaches its positive rail at +8191, one code below 1.0.
    // Carry that indication with the conversion, independently of site gain.
    reg [4:0] v_pos_rail,i_pos_rail;
    wire [25:0] target={steps,16'b0};
    always @(posedge clk) begin
        if(!rst_n) begin
            vsub<=0; isub<=0; vp<=0; ip<=0; v_q<=0; i_q<=0;
            pipe<=0; volts<=0; amps<=0; uv_lhs<=0; uv_rhs<=0; uv_target<=0;
            v_pos_rail<=0; i_pos_rail<=0;
        end else begin
            pipe<={pipe[3:0],adc_fresh};
            v_pos_rail<={v_pos_rail[3:0],adc_fresh && raw_v==14'h1fff};
            i_pos_rail<={i_pos_rail[3:0],adc_fresh && raw_i==14'h1fff};
            if(adc_fresh) begin
                vsub<=vb>v_zero ? vb-v_zero : 0;
                isub<=ib>i_zero ? ib-i_zero : 0;
            end
            vp<=vsub*v_gain;
            ip<=isub*i_gain;
            v_q<=|vp[31:28] ? 16'hffff : vp[27:12];
            i_q<=|ip[31:28] ? 16'hffff : ip[27:12];
            volts<=v_q*10'd750;
            amps<=i_q*9'd500;
            uv_target<=steps*(7'd100-uv_pct);
            uv_lhs<=volts*7'd100;
            uv_rhs<={uv_target,16'b0};
        end
    end
    // Immediate hardware arc / overcurrent inputs remain independent of this
    // sample-based backstop. Trip at sample N of N consecutive high samples.
    reg [5:0] oc_samples;
    always @(posedge clk) begin
        if(!rst_n) begin
            ov<=0; oc<=0; uv<=0; sample<=0; oc_samples<=0;
        end else begin
            sample<=pipe[4];
            if(pipe[4]) begin
                // 1.0 cannot be encoded in Q0.16. Treat clipping as unsafe
                // even when the configured OV point is exactly full scale.
                ov<=(volts>={ov_steps,16'b0}) || (v_q==16'hffff) || v_pos_rail[4];
                if(amps>={1'b0,oc_amps,16'b0} || i_pos_rail[4]) begin
                    if(oc_samples<63) oc_samples<=oc_samples+1'b1;
                    oc<=(oc_samples+7'd1>=arc_us);
                end else begin
                    oc<=0; oc_samples<=0;
                end
            end
            if(!running || !uv_enable) uv<=0;
            else if(pipe[4]) uv<=(uv_lhs<uv_rhs);
        end
    end

    reg was_running;
    reg [4:0] samples;
    reg [30:0] sum;
    wire [30:0] next_sum=sum+volts;
    wire [25:0] mean=next_sum[30:5];
    // +/- 0.625 step deadband (125 V). At most one correction / 32 pairs.
    // No accumulated error while ramping, clamped or disabled.
    always @(posedge clk) begin
        if(!rst_n) begin
            regulated<=0; sum<=0; samples<=0; peak_i<=0; peak_v<=0; was_running<=0;
        end else begin
            was_running<=running;
            if(running && !was_running) begin
                peak_i<=pipe[4] ? i_q : 0;
                peak_v<=pipe[4] ? v_q : 0;
            end
            else if(running && pipe[4]) begin
                if(v_q>peak_v) peak_v<=v_q;
                if(i_q>peak_i) peak_i<=i_q;
            end
            if(!running || !plateau || trim_steps==0) begin
                regulated<=steps; samples<=0; sum<=0;
            end else if(pipe[4]) begin
                samples<=samples+1'b1;
                if(samples==31) begin
                    sum<=0;
                    if(mean+26'd40960<target &&
                       regulated<steps+trim_steps &&
                       regulated+1'b1<ov_steps && regulated<600)
                        regulated<=regulated+1'b1;
                    else if(mean>target+26'd40960 &&
                            regulated>steps-trim_steps && regulated>1)
                        regulated<=regulated-1'b1;
                end else sum<=next_sum;
            end
        end
    end
endmodule
