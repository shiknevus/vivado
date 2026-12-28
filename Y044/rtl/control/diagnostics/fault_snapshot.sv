`timescale 1ns/1ps
// Coherent first-fault capture. The trigger word immediately before shutdown
// is retained. A manual capture takes the current word instead.
module fault_snapshot (
    input wire clk, rst_n, first_fault, manual_snap,
    input wire [31:0] now_us, faults, pulse_count, status,
    input wire [15:0] v_q, i_q,
    input wire [167:0] triggers, loss, quarantine,
    output reg [167:0] snap_tx, snap_loss, snap_bad,
    output reg [31:0] snap_time, snap_fault, snap_vi, snap_count, snap_status
);
    reg [167:0] last_tx;
    always @(posedge clk) begin
        if (!rst_n) begin
            snap_tx<=0; snap_loss<=0; snap_bad<=0; last_tx<=0;
            snap_time<=0; snap_fault<=0; snap_vi<=0; snap_count<=0; snap_status<=0;
        end else begin
            last_tx<=triggers;
            if (manual_snap || first_fault) begin
                snap_time<=now_us; snap_fault<=faults; snap_vi<={v_q,i_q};
                snap_count<=pulse_count; snap_status<=status;
                snap_tx<=first_fault ? last_tx : triggers;
                snap_loss<=loss; snap_bad<=quarantine;
            end
        end
    end
endmodule
