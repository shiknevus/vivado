`timescale 1ns/1ps
// Validates already decoded frames in the receiving clock domain.
// An invalid frame drops online immediately. An interval of TIMEOUT_CYCLES
// with no frames raises one error per outage. The next good frame re-seeds
// the sequence counter. The payload register never accepts an invalid word.
// A consumer must use fresh or online to qualify the last retained payload.
module frame_guard #(
    parameter integer SEQ_W = 4,
    parameter integer DATA_W = 28,
    parameter integer TIMEOUT_CYCLES = 250,
    parameter integer GOOD_FRAMES = 3,
    parameter [DATA_W-1:0] RESET_DATA = 0
) (
    input  wire clk, rst_n,
    input  wire valid, frame_ok,
    input  wire [SEQ_W-1:0] seq_in,
    input  wire [DATA_W-1:0] payload,
    output reg  [DATA_W-1:0] data,
    output reg  [SEQ_W-1:0] last_seq,
    output reg  fresh, online,
    output reg  [31:0] errors
);
    localparam integer AGE_W = TIMEOUT_CYCLES > 1 ? $clog2(TIMEOUT_CYCLES) : 1;
    localparam integer COUNT_W = GOOD_FRAMES > 1 ? $clog2(GOOD_FRAMES+1) : 1;
    reg [AGE_W-1:0] age;
    reg [COUNT_W-1:0] streak;
    wire [SEQ_W-1:0] expected = last_seq + 1'b1;
    wire accepted = frame_ok && (streak == 0 || seq_in == expected);

    always @(posedge clk) begin
        if (!rst_n) begin
            online <= 0;
            fresh <= 0;
            age <= 0;
            streak <= 0;
            errors <= 0;
            data <= RESET_DATA;
            last_seq <= 0;
        end else begin
            fresh <= 0;
            if (valid) begin
                age <= 0;
                last_seq <= seq_in;
                if (accepted) begin
                    if (streak < GOOD_FRAMES) streak <= streak + 1'b1;
                    online <= (streak >= GOOD_FRAMES-1);
                    fresh <= (streak >= GOOD_FRAMES-1);
                    data <= payload;
                end else begin
                    errors <= errors + 1'b1;
                    streak <= 0;
                    online <= 0;
                end
            end else if (age >= TIMEOUT_CYCLES-1) begin
                if (online) errors <= errors + 1'b1;
                streak <= 0;
                online <= 0;
            end else begin
                age <= age + 1'b1;
            end
        end
    end
endmodule
