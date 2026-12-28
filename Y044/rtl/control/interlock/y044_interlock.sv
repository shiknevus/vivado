`timescale 1ns/1ps
// Y044 permit and inhibit matrix. Synchronous, normalized inputs only.
// No physical pin mapping, edge detection or register writes in this layer.
module y044_interlock #(
    parameter integer STABLE_US = 10000
) (
    input wire clk, rst_n, tick_us,
    input y044_pkg::config_t cfg,
    input wire configured, dirty, power_on, power_fb, heartbeat, safety_ok, plc_ok,
    input wire ov, oc, uv, impossible, feasible,
    input wire [5:0] hw,
    input wire link_ok, adc_ok, reset_n_s, idle,
    input wire [2:0] failed, state,
    input wire [31:0] faults, rest_left,
    input wire [7:0] cmd, opcode,
    input wire [1:0] closed_ok, busy,
    input wire [3:0] permits,
    output wire healthy, plc_enable_n, ready, settled, close_permit,
    output wire [31:0] inhibit, persistent_fault, idle_trip,
    output reg permit_cmd, supervised
);
    import y044_pkg::*;
    // Logical interlocks. An active fault, a persistent fault after reset,
    // and a normal unfulfilled starting condition are intentionally distinct.
    wire limits_valid=configured && cfg.oc_amps!=0;
    wire settings_ok=limits_valid && !dirty && (cfg.steps!=0) && (cfg.width_ms!=0);
    wire measured_ov=limits_valid && ov;
    wire measured_oc=limits_valid && oc;
    wire supply_ok=power_on && power_fb;
    wire base_ok=rst_n && settings_ok && supply_ok && safety_ok && heartbeat &&
        !measured_ov && !measured_oc && !uv && !impossible && feasible && hw==0 &&
        link_ok && adc_ok && reset_n_s && failed==0;
    // Assert PLC enable before waiting for PLC status to avoid circular handshake.
    assign plc_enable_n=!(base_ok && state!=ST_FAULT && state!=ST_RESET);
    wire preflight=base_ok && plc_ok;
    wire close_base=preflight && state==ST_IDLE && faults==0;
    wire close_stable;
    qualify_level #(.TICKS(STABLE_US)) u_close_time (
        .clk(clk), .rst_n(rst_n), .tick(tick_us),
        .level(close_base && cmd!=CMD_COMMIT), .qualified(close_stable)
    );
    assign close_permit=close_base && close_stable;
    qualify_level #(.TICKS(STABLE_US)) u_run_time (
        .clk(clk), .rst_n(rst_n), .tick(tick_us),
        .level(preflight && (&closed_ok) && !(|busy) && state!=ST_RESET &&
               state!=ST_FAULT && cmd!=CMD_COMMIT),
        .qualified(settled)
    );
    assign healthy=preflight && (&closed_ok) && !(|busy) && faults==0 &&
        state!=ST_RESET && state!=ST_FAULT && settled;
    assign ready=healthy && idle && rest_left==0;
    assign inhibit={9'd0,!settings_ok,failed,1'b0,uv,measured_oc,measured_ov,
        (!feasible || impossible),!heartbeat,!adc_ok,!link_ok,
        !closed_ok[1],!closed_ok[0],!supply_ok,!safety_ok,!plc_ok,hw};
    assign persistent_fault=inhibit & 32'h003980bf;
    // Before optical transmitters are powered their idle state can be dark.
    // Once preflight has succeeded, also annunciate a hard trip while idle.
    always @(posedge clk) begin
        if(!rst_n || !power_on || state==ST_RESET) supervised<=0;
        else if(close_permit) supervised<=1;
    end
    assign idle_trip={10'd0,failed,5'd0,(power_on && !heartbeat),5'd0,
                      (power_on && !safety_ok),1'b0,(hw & {6{supervised}})};
    always @* begin
        case(opcode)
            CMD_COMMIT: permit_cmd=idle;
            CMD_ARM: permit_cmd=ready;
            CMD_START: permit_cmd=(state==ST_ARM && cfg.mode!=EXTERNAL && healthy);
            CMD_STOP,CMD_OFF,CMD_ACK,CMD_SNAPSHOT: permit_cmd=1;
            CMD_CLEAR: permit_cmd=(state!=ST_RESET);
            CMD_ON: permit_cmd=(idle || state==ST_FAULT) && safety_ok && !power_on && !failed[2] && !power_fb;
            CMD_CLOSE1: permit_cmd=idle && permits[0];
            CMD_OPEN1: permit_cmd=permits[1];
            CMD_CLOSE2: permit_cmd=idle && permits[2];
            CMD_OPEN2: permit_cmd=permits[3];
            default: permit_cmd=0;
        endcase
    end
endmodule
