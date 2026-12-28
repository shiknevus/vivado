`timescale 1ns/1ps
// Y044 A4 controller, 100 MHz. Pin levels are normalized by the board layer.
// No write path from software to individual trigger bits.
module y044_control #(
    parameter integer REST_US=300000000,
    parameter integer GUARD_US=1000000,
    parameter integer RESET_US=1000, SETTLE_US=1000,
    parameter integer ARM_US=30000000,
    parameter integer WATCHDOG_US=250000,
    parameter integer STABLE_US=10000,
    parameter integer COIL_US=100000, FB_US=2000000
) (
    input wire clk,rst_n,
    input wire bus_en, input wire [3:0] bus_we,
    input wire [11:0] bus_addr,input wire [31:0] bus_wdata,output wire [31:0] bus_rdata,
    input wire [5:0] trip_pins,
    input wire ext_reset_n,ext_enable_n,ext_time_n,
    input wire plc_ok_i,safety_ok_i,remote_i,power_fb_i,
    input wire [4:0] h1_i,h2_i,
    input wire link_ok,link_fresh, input wire [167:0] loss,
    input wire [31:0] link_errors, input wire [8:0] link_seq,
    input wire adc_ok,adc_fresh, input wire [13:0] raw_v,raw_i,
    input wire [31:0] adc_errors,
    output reg [167:0] triggers, output reg reply,
    output wire healthy,plc_enable_n,reset_light,ov_light,oc_light,
    output wire power_on,output wire [3:0] coils,
    output wire red,yellow,green,buzzer,room_v_fv,room_i_fv
);
    import y044_pkg::*;
    wire tick_us;
    reg [31:0] now_us;
    tick_gen #(.PERIOD(100)) u_tick (.clk(clk), .rst_n(rst_n), .tick(tick_us));
    always @(posedge clk) begin
        if (!rst_n) now_us <= 0;
        else if (tick_us) now_us <= now_us + 1'b1;
    end

    wire [4:0] h1,h2;
    wire remote,power_fb,plc_ok,safety_ok;
    wire en_n,time_n,reset_n_s;
    wire clear_inputs;
    wire [5:0] hw;
    levels_sync #(.W(14)) u_panel (
        .clk(clk), .rst_n(rst_n), .pins({h1_i,h2_i,plc_ok_i,safety_ok_i,remote_i,power_fb_i}),
        .levels({h1,h2,plc_ok,safety_ok,remote,power_fb})
    );
    levels_sync #(.W(3),.INIT(3'b111)) u_ext (
        .clk(clk), .rst_n(rst_n), .pins({ext_reset_n,ext_enable_n,ext_time_n}),
        .levels({reset_n_s,en_n,time_n})
    );
    trip_capture #(.W(6)) u_trips (
        .clk(clk), .rst_n(rst_n), .trip(trip_pins), .clear(clear_inputs), .latched(hw)
    );
    reg reset_prev,reset_seen;
    reg [3:0] warmup;
    always @(posedge clk) begin
        if(!rst_n) begin reset_prev<=0; reset_seen<=0; warmup<=0; end
        else begin
            reset_prev<=reset_n_s;
            if(warmup<15) warmup<=warmup+1'b1;
            else if(reset_n_s) reset_seen<=1;
        end
    end
    wire ext_rst=reset_seen && reset_prev && !reset_n_s;
    wire ext_gate=!en_n && !time_n;

    config_t cfg;
    wire [7:0] opcode;
    wire execute,configured,heartbeat,dirty;
    wire [15:0] invalid;
    wire [7:0] cmd=execute ? opcode : 0;
    wire permit_cmd;
    wire [31:0] status,faults,rd_regs,rd_trace;
    reg [2047:0] telem;
    wire [2:0] state;
    wire [1:0] busy,closed_ok;
    wire [2:0] failed;
    wire [3:0] permits;
    wire idle=(state==ST_IDLE) && !(|busy);
    wire engaged,running,qualified,stop_now,ext_start;
    wire [3:0] phase;
    wire [31:0] pulse_count,rest_left,elapsed_us;
    wire [31:0] inhibit,persistent_fault,idle_trip;
    wire reset_req=(cmd==CMD_CLEAR) || ext_rst;

    control_regs #(.WATCHDOG_US(WATCHDOG_US)) u_regs (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .remote(remote), .en(bus_en), .we(bus_we),
        .addr(bus_addr), .wdata(bus_wdata), .rdata(rd_regs), .status(status), .faults(faults),
        .telemetry(telem), .idle(idle), .permit_cmd(permit_cmd), .opcode(opcode),
        .execute(execute), .configured(configured), .cfg(cfg), .heartbeat(heartbeat),
        .dirty(dirty), .invalid(invalid)
    );
    reg trace_output;
    always @(posedge clk) if(bus_en) trace_output<=bus_addr>=12'h800 && bus_addr[1:0]==0;
    assign bus_rdata=trace_output ? rd_trace : rd_regs;

    wire [15:0] v_q,i_q,peak_v,peak_i;
    wire [9:0] demand,regulated;
    wire plateau,ov,oc,uv,sample;
    vi_monitor u_vi (
        .clk(clk), .rst_n(rst_n), .steps(cfg.steps), .ov_steps(cfg.ov_steps),
        .oc_amps(cfg.oc_amps), .uv_pct(cfg.uv_pct), .arc_us(cfg.arc_us),
        .trim_steps(cfg.trim_steps), .v_zero(cfg.v_zero), .i_zero(cfg.i_zero), .v_gain(cfg.v_gain),
        .i_gain(cfg.i_gain), .raw_v(raw_v), .raw_i(raw_i), .adc_fresh(adc_fresh),
        .running(running), .plateau(plateau), .uv_enable(qualified), .v_q(v_q), .i_q(i_q),
        .regulated(regulated), .ov(ov), .oc(oc), .uv(uv), .peak_v(peak_v), .peak_i(peak_i),
        .sample(sample)
    );
    linear_ramp u_ramp (
        .clk(clk), .rst_n(rst_n), .running(running), .target(cfg.steps), .rise_us(cfg.rise_us),
        .regulated(regulated), .demand(demand), .plateau(plateau)
    );
    threshold_tx #(.FS(750)) u_vset (
        .clk(clk), .rst_n(rst_n), .enable(configured && power_on), .setting(cfg.ov_steps),
        .light(ov_light)
    );
    threshold_tx #(.FS(500)) u_iset (
        .clk(clk), .rst_n(rst_n), .enable(configured && power_on), .setting({1'b0,cfg.oc_amps}),
        .light(oc_light)
    );
    // Task-book telemetry to the separate control-room F/V receivers.
    // Do not steal any of the explicitly spare AP7 transmitters.
    wire fv_valid=adc_ok && configured && power_on;
    threshold_tx #(.FS(65536),.WIDTH(16)) u_vmon (
        .clk(clk), .rst_n(rst_n), .enable(fv_valid), .setting(v_q), .light(room_v_fv)
    );
    threshold_tx #(.FS(65536),.WIDTH(16)) u_imon (
        .clk(clk), .rst_n(rst_n), .enable(fv_valid), .setting(i_q), .light(room_i_fv)
    );

    wire [167:0] blocked,quarantine,plan;
    wire feasible,impossible;
    wire [7:0] available_kv;
    wire [2:0] available_fine;
    wire [31:0] changes;
    psm_monitor u_monitor (
        .clk(clk), .rst_n(rst_n), .clear(clear_inputs), .running(running), .qualified(qualified),
        .fresh(link_fresh), .loss(loss), .selected(triggers), .offline(cfg.offline),
        .target(cfg.steps), .quarantine(quarantine), .blocked(blocked), .changes(changes),
        .available_kv(available_kv), .available_fine(available_fine), .feasible(feasible)
    );
    psm_allocator u_alloc (
        .clk(clk), .rst_n(rst_n), .steps(demand), .blocked(blocked), .phase(phase),
        .selected(plan), .impossible(impossible)
    );

    // Both breaker channels and the pulse engine share the same permit matrix.
    wire close_permit, settled, ready, supervised;
    y044_interlock #(.STABLE_US(STABLE_US)) u_interlock (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .cfg(cfg),
        .configured(configured), .dirty(dirty), .power_on(power_on), .power_fb(power_fb),
        .heartbeat(heartbeat), .safety_ok(safety_ok), .plc_ok(plc_ok),
        .ov(ov), .oc(oc), .uv(uv), .impossible(impossible), .feasible(feasible), .hw(hw),
        .link_ok(link_ok), .adc_ok(adc_ok), .reset_n_s(reset_n_s), .idle(idle),
        .failed(failed), .state(state), .faults(faults), .rest_left(rest_left),
        .cmd(cmd), .opcode(opcode), .closed_ok(closed_ok), .busy(busy), .permits(permits),
        .healthy(healthy), .plc_enable_n(plc_enable_n), .ready(ready), .settled(settled),
        .close_permit(close_permit), .inhibit(inhibit), .persistent_fault(persistent_fault),
        .idle_trip(idle_trip), .permit_cmd(permit_cmd), .supervised(supervised)
    );
    cabinet #(.COIL_US(COIL_US),.FB_US(FB_US)) u_cab (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .clear(clear_inputs), .heartbeat(heartbeat),
        .safety_ok(safety_ok), .power_fb(power_fb), .close_permit(close_permit), .h1(h1), .h2(h2),
        .cmd(cmd), .permits(permits), .coils(coils), .closed_ok(closed_ok), .busy(busy),
        .failed(failed), .power_on(power_on)
    );
    pulse_engine #(.REST_US(REST_US),.RESET_US(RESET_US),.SETTLE_US(SETTLE_US),
        .GUARD_US(GUARD_US),.ARM_US(ARM_US)) u_seq (
        .clk(clk), .rst_n(rst_n), .tick_us(tick_us), .mode(cfg.mode), .width_ms(cfg.width_ms),
        .period_us(cfg.period_us), .pulses(cfg.pulses), .cmd(cmd), .ext_gate(ext_gate),
        .reset_req(reset_req), .inhibit(inhibit), .persistent_fault(persistent_fault),
        .idle_trip(idle_trip), .state(state), .faults(faults), .pulse_count(pulse_count),
        .rest_left(rest_left), .elapsed_us(elapsed_us), .phase(phase), .engaged(engaged),
        .running(running), .qualified(qualified), .reset_light(reset_light),
        .clear_inputs(clear_inputs), .stop_now(stop_now), .ext_start(ext_start)
    );

    // Output registers are the only path to the 168 transmitters. A blocked
    // cell is removed as soon as it is quarantined, before the new plan arrives.
    always @(posedge clk) begin
        if(!rst_n || !(running || ext_start) || stop_now || !reset_n_s) begin
            triggers<=0; reply<=0;
        end else begin
            triggers<=plan & ~blocked; reply<=1;
        end
    end
    reg silent,was_running,was_fault;
    wire faulted=|faults;
    always @(posedge clk) begin
        if(!rst_n) begin silent<=0; was_running<=0; was_fault<=0; end
        else begin
            was_running<=running; was_fault<=faulted;
            if(!faulted || !was_fault) silent<=0;
            else if(cmd==CMD_ACK) silent<=1;
        end
    end
    assign red=rst_n && (faulted || (power_on && (|hw)));
    assign yellow=rst_n && !red && (!ready || engaged);
    assign green=rst_n && !red && !yellow;
    assign buzzer=rst_n && faulted && !silent;
    assign status={11'd0,settled,dirty,engaged,silent,faulted,power_fb,qualified,
        !plc_enable_n,remote,reset_light,(rest_left!=0),adc_ok,link_ok,power_on,
        reply,ready,heartbeat,configured,state};

    // Coherent frozen state for post-mortem diagnostics. Keep the command
    // immediately preceding a trip, even after the output registers clear.
    wire [167:0] snap_tx,snap_loss,snap_bad;
    wire [31:0] snap_time,snap_fault,snap_vi,snap_count,snap_status;
    wire first_fault=(!was_fault && faulted);
    wire manual_snap=cmd==CMD_SNAPSHOT;
    wire freeze=manual_snap || first_fault || (was_running && !running);
    wire [31:0] trace_info;
    trace_recorder u_trace (
        .clk(clk), .rst_n(rst_n),
        .arm((cmd==CMD_ARM || (!was_running && running && pulse_count>1))), .freeze(freeze),
        .sample(sample), .v_q(v_q), .i_q(i_q), .read_index(bus_addr[10:2]), .rd(rd_trace),
        .info(trace_info)
    );
    fault_snapshot u_snapshot (
        .clk(clk), .rst_n(rst_n), .first_fault(first_fault), .manual_snap(manual_snap),
        .now_us(now_us), .faults(faults), .pulse_count(pulse_count), .status(status),
        .v_q(v_q), .i_q(i_q), .triggers(triggers), .loss(loss), .quarantine(quarantine),
        .snap_tx(snap_tx), .snap_loss(snap_loss), .snap_bad(snap_bad),
        .snap_time(snap_time), .snap_fault(snap_fault), .snap_vi(snap_vi),
        .snap_count(snap_count), .snap_status(snap_status)
    );

    // Read-only telemetry window. Word layout is defined in docs/registers.md.
    always @* begin
        telem=0;
        telem[0*32+:32]=inhibit;
        telem[1*32+:32]=rest_left;
        telem[2*32+:32]=pulse_count;
        telem[3*32+:32]=elapsed_us;
        telem[4*32+:32]={2'd0,raw_v,2'd0,raw_i};
        telem[5*32+:32]={v_q,i_q};
        telem[6*32+:32]={peak_v,peak_i};
        telem[7*32+:32]={6'd0,regulated,6'd0,demand};
        telem[8*32+:32]={3'd0,reset_n_s,en_n,time_n,hw,coils,busy,h2,h1,safety_ok,plc_ok,power_fb,remote};
        telem[9*32+:32]=link_errors;
        telem[10*32+:32]=adc_errors;
        telem[11*32+:32]=changes;
        telem[12*32+:32]=trace_info;
        telem[13*32+:32]={phase,4'd0,available_fine,available_kv,4'd0,link_seq};
        telem[14*32+:32]=now_us;
        telem[15*32+:32]=snap_fault;
        telem[16*32+:168]=loss;
        telem[22*32+:168]=quarantine;
        telem[28*32+:168]=triggers;
        telem[34*32+:168]=snap_tx;
        telem[40*32+:168]=snap_loss;
        telem[46*32+:168]=snap_bad;
        telem[52*32+:32]=snap_time;
        telem[53*32+:32]=snap_vi;
        telem[54*32+:32]=snap_count;
        telem[55*32+:32]=snap_status;
        telem[56*32+:32]={22'd0,cfg.steps};
        telem[57*32+:32]=cfg.period_us;
        telem[58*32+:32]=cfg.pulses;
        telem[59*32+:32]={cfg.mode,6'd0,cfg.width_ms,cfg.rise_us};
        telem[60*32+:32]={2'd0,cfg.trim_steps,cfg.uv_pct,cfg.arc_us,cfg.oc_amps,7'd0};
        telem[61*32+:32]={22'd0,cfg.ov_steps};
        telem[62*32+:32]=REST_US;
        telem[63*32+:32]=GUARD_US;
    end
endmodule
