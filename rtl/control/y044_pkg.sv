`timescale 1ns/1ps
// Y044 controller commands, states and configuration transaction.
package y044_pkg;
    // Command word 0x5944_00xx. Commands are pulses, never maintained bits.
    localparam [7:0] CMD_COMMIT = 8'h01, CMD_ARM = 8'h02, CMD_START = 8'h03,
        CMD_STOP = 8'h04, CMD_CLEAR = 8'h05, CMD_ON = 8'h10, CMD_OFF = 8'h11,
        CMD_CLOSE1 = 8'h12, CMD_OPEN1 = 8'h13, CMD_CLOSE2 = 8'h14, CMD_OPEN2 = 8'h15,
        CMD_SNAPSHOT = 8'h20, CMD_ACK = 8'h21;
    localparam [2:0] ST_IDLE=0, ST_ARM=1, ST_PULSE=2, ST_GAP=3, ST_RESET=4, ST_FAULT=5;
    localparam [1:0] SINGLE=0, TRAIN=1, EXTERNAL=2;
    // Config mirrors are committed in one clock and frozen while armed.
    typedef struct packed {
        logic [1:0] mode;
        logic [9:0] steps;
        logic [9:0] rise_us;
        logic [13:0] width_ms;
        logic [31:0] period_us;
        logic [31:0] pulses;
        logic [9:0] ov_steps;
        logic [8:0] oc_amps;
        logic [3:0] uv_pct;
        logic [5:0] arc_us;
        logic [3:0] trim_steps;
        logic [13:0] v_zero;
        logic [13:0] i_zero;
        logic [17:0] v_gain;
        logic [17:0] i_gain;
        logic [167:0] offline;
    } config_t;
endpackage
