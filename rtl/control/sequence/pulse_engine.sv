`timescale 1ns/1ps
module pulse_engine #(
    parameter integer REST_US=300000000,     // Rest at boot and between shots/trains
    parameter integer RESET_US=1000,
    parameter integer SETTLE_US=1000,
    parameter integer GUARD_US=1000000,
    parameter integer ARM_US=30000000
) (
    input wire clk,rst_n,tick_us,
    input wire [1:0] mode,
    input wire [13:0] width_ms,
    input wire [31:0] period_us,
    input wire [31:0] pulses,
    input wire [7:0] cmd, input wire ext_gate,reset_req,
    input wire [31:0] inhibit, input wire [31:0] persistent_fault,
    input wire [31:0] idle_trip,
    output reg [2:0] state, output reg [31:0] faults,
    output reg [31:0] pulse_count,rest_left,elapsed_us,
    output reg [3:0] phase,
    output wire engaged,running,qualified,reset_light,clear_inputs,
    output wire stop_now, ext_start
);
    import y044_pkg::*;
    reg [6:0] sub_us;
    reg [31:0] reset_left,arm_left;
    reg saw_low;
    reg [23:0] width;
    reg [31:0] period;
    wire us_end=(sub_us==99);
    wire end_width=us_end && (elapsed_us+1>=width);
    wire end_period=us_end && (elapsed_us+1>=period);
    wire external=mode==EXTERNAL;
    wire more=(mode==TRAIN) && (pulses==0 || pulse_count<pulses);
    wire timeout_ext=running && external && ext_gate && end_width;
    wire [31:0] abort_cause=inhibit | (timeout_ext ? 32'h00040000 : 0);
    assign engaged=state==ST_ARM || state==ST_PULSE || state==ST_GAP;
    assign running=state==ST_PULSE;
    assign qualified=running && (elapsed_us>=GUARD_US);
    assign reset_light=state==ST_RESET && reset_left>SETTLE_US;
    assign clear_inputs=state==ST_RESET && reset_left>4;
    wire halt=cmd==CMD_STOP || cmd==CMD_OFF || cmd==CMD_OPEN1 || cmd==CMD_OPEN2;
    assign stop_now=halt || reset_req || (external && !ext_gate) || (|abort_cause);
    // Both external edges reach the reply register with equal latency.
    assign ext_start=state==ST_ARM && external && saw_low && ext_gate && arm_left!=0;

    // A local 100-cycle microsecond starts on the leading edge. The global
    // microsecond strobe never shortens the commanded width or repeat period.
    always @(posedge clk) begin
        width<=width_ms*24'd1000;
        period<=period_us;
        if(!rst_n) begin
            state<=ST_IDLE; faults<=0; rest_left<=REST_US; elapsed_us<=0;
            sub_us<=0; reset_left<=0; pulse_count<=0; phase<=9;
            arm_left<=0; saw_low<=0;
        end else begin
            // One guard tick covers the phase of the free-running timebase.
            if(running) rest_left<=REST_US+1;
            else if(tick_us && rest_left!=0) rest_left<=rest_left-1'b1;
            if(running || state==ST_GAP) begin
                if(us_end) begin sub_us<=0; elapsed_us<=elapsed_us+1'b1; end
                else sub_us<=sub_us+1'b1;
            end
            if(engaged && (|abort_cause)) begin
                state<=ST_FAULT; faults<=faults | abort_cause;
            end else if(reset_req && state!=ST_RESET) begin
                state<=ST_RESET; reset_left<=RESET_US+SETTLE_US;
            end else if(halt && engaged) state<=ST_IDLE;
            else case(state)
                ST_IDLE: begin
                    if(|idle_trip) begin faults<=faults | idle_trip; state<=ST_FAULT; end
                    else if(cmd==CMD_ARM && rest_left==0 && inhibit==0) begin
                        state<=ST_ARM; pulse_count<=0; arm_left<=ARM_US;
                        saw_low<=!ext_gate;
                        phase<=(phase==9) ? 0 : phase+1'b1;
                    end
                end
                ST_ARM: begin
                    if(!ext_gate) saw_low<=1;
                    if(tick_us && arm_left!=0) arm_left<=arm_left-1'b1;
                    if(arm_left==0) state<=ST_IDLE;
                    else if(ext_start || (!external && cmd==CMD_START)) begin
                        state<=ST_PULSE; pulse_count<=1; sub_us<=0; elapsed_us<=0;
                    end
                end
                ST_PULSE: begin
                    if(external && !ext_gate) state<=ST_IDLE;
                    else if(end_width) state<=more ? ST_GAP : ST_IDLE;
                end
                ST_GAP: if(end_period) begin
                    state<=ST_PULSE; pulse_count<=pulse_count+1'b1; sub_us<=0; elapsed_us<=0;
                end
                ST_RESET: begin
                    if(tick_us && reset_left!=0) reset_left<=reset_left-1'b1;
                    if(reset_left==0) begin
                        if(persistent_fault==0) begin faults<=0; state<=ST_IDLE; end
                        else begin faults<=faults | persistent_fault; state<=ST_FAULT; end
                    end
                end
                ST_FAULT: faults<=faults | idle_trip;
                default: begin state<=ST_FAULT; faults<=32'h80000000; end
            endcase
        end
    end
endmodule
