`timescale 1ns/1ps
// Runs from rtl/lib only. No board package, vendor IP or Y044 project needed.
module tb_common;
    reg clk=0, slow=0, arst_n=0;
    always #5 clk=~clk;
    always #7.301 slow=~slow;
    wire rst_n, dst_n;
    reset_sync r_src(.clk(clk),.arst_n(arst_n),.rst_n(rst_n));
    reset_sync r_dst(.clk(slow),.arst_n(arst_n),.rst_n(dst_n));

    reg level=0;
    wire tick, every, qualified;
    tick_gen #(.PERIOD(5)) u_div(.clk(clk),.rst_n(rst_n),.tick(tick));
    tick_gen #(.PERIOD(1)) u_one(.clk(clk),.rst_n(rst_n),.tick(every));
    qualify_level #(.TICKS(3)) u_stable(
        .clk(clk),.rst_n(rst_n),.tick(tick),.level(level),.qualified(qualified));
    integer cycles=0;
    always @(posedge clk) begin
        if (!rst_n) cycles=0;
        else begin
            cycles=cycles+1;
            if (tick!==(cycles%5==0) || every!==1) $fatal(1,"tick period %0d",cycles);
        end
    end

    // Keep the producer busy and change the unaccepted word every clock.
    // Only the 128 acknowledged transfers may reach the slow domain.
    reg push=0;
    reg [15:0] source_word=0;
    wire ready, valid;
    wire [15:0] target_word;
    frame_mailbox #(.W(16)) u_mail (
        .s_clk(clk),.s_rst_n(rst_n),.push(push),.payload(source_word),.ready(ready),
        .d_clk(slow),.d_rst_n(dst_n),.valid(valid),.data(target_word));
    reg [15:0] expected [0:127];
    integer sent=0,received=0,busy=0;
    always @(posedge clk) if (rst_n && push) begin
        if (ready) begin expected[sent]=source_word; sent=sent+1; end
        else busy=busy+1;
    end
    always @(negedge slow) if (dst_n && valid) begin
        if (received>=sent || target_word!==expected[received]) $fatal(1,"mailbox %0d",received);
        received=received+1;
    end

    // Small non-power-of-two settings exercise terminal counts and rollover.
    reg incoming=0, good=0;
    reg [2:0] seq_in=0;
    reg [7:0] payload=0;
    wire [2:0] last_seq;
    wire [7:0] saved;
    wire fresh,online;
    wire [31:0] errors;
    frame_guard #(.SEQ_W(3),.DATA_W(8),.TIMEOUT_CYCLES(5),.GOOD_FRAMES(3),
                  .RESET_DATA(8'hff)) u_guard(
        .clk(clk),.rst_n(rst_n),.valid(incoming),.frame_ok(good),
        .seq_in(seq_in),.payload(payload),.data(saved),.last_seq(last_seq),
        .fresh(fresh),.online(online),.errors(errors));
    integer checks=0;
    task automatic check_frame(input reg present, ok, input reg [2:0] id,
                               input reg [7:0] value, wanted, input reg on, news,
                               input integer count);
        begin
            incoming=present; good=ok; seq_in=id; payload=value;
            @(negedge clk);
            checks=checks+1;
            if ({online,fresh,saved,errors}!=={on,news,wanted,count} ||
                (present && last_seq!==id)) $fatal(1,"frame guard case %0d",checks);
        end
    endtask

    reg enable=0;
    wire fv;
    threshold_tx #(.FS(10),.WIDTH(4),.DIVISOR(4)) u_rate(
        .clk(clk),.rst_n(rst_n),.enable(enable),.setting(4'd5),.light(fv));
    integer rises=0;
    always @(posedge fv) if (enable) rises=rises+1;

    reg close_cmd=0,open_cmd=0;
    wire can_close,can_open,closed_ok,closing,opening,active,failed;
    breaker #(.COIL_US(3),.FB_US(6)) u_switch(
        .clk(clk),.rst_n(rst_n),.tick_us(every),.clear(1'b0),.fb(5'b10101),
        .close_permit(1'b1),.close_cmd(close_cmd),.open_cmd(open_cmd),.cancel_close(1'b0),
        .can_close(can_close),.can_open(can_open),.closed_ok(closed_ok),
        .close_out(closing),.open_out(opening),.busy(active),.failed(failed));

    wire cs_n,sclk,ch_sel,pden,pair_valid;
    wire [13:0] raw_i,raw_v;
    ads7945_pair u_adc(
        .clk(clk),.rst_n(rst_n),.miso(1'b1),.cs_n(cs_n),.sclk(sclk),.ch_sel(ch_sel),
        .pden(pden),.raw_i(raw_i),.raw_v(raw_v),.pair_valid(pair_valid));
    integer samples=0,last_sample=0;
    always @(negedge clk) if (rst_n && pair_valid) begin
        if ({raw_i,raw_v}!==28'hfffffff || pden || (samples && cycles-last_sample!=200))
            $fatal(1,"ADC pairing");
        samples=samples+1; last_sample=cycles;
    end

    integer k;
    initial begin
        #41.5;
        if (rst_n!==0 || dst_n!==0) $fatal(1,"reset assertion");
        arst_n=1;
        repeat(2) begin @(negedge clk); if (rst_n!==0) $fatal(1,"early release"); end
        @(negedge clk);
        if (rst_n!==1 || saved!==8'hff || qualified!==0) $fatal(1,"reset release");
        level=1;
        repeat(14) begin @(negedge clk); if (qualified!==0) $fatal(1,"early qualification"); end
        @(negedge clk); if (qualified!==1) $fatal(1,"qualification");
        level=0; @(negedge clk);
        if (qualified!==0 || !can_close) $fatal(1,"synchronous withdrawal");
        close_cmd=1; @(negedge clk); close_cmd=0;
        if (!closing || opening) $fatal(1,"close");
        open_cmd=1; @(negedge clk); open_cmd=0;
        if (closing || !opening) $fatal(1,"open priority");
        repeat(5) @(negedge clk);
        if (failed || active || closing || opening) $fatal(1,"open acknowledge");
        enable=1; repeat(80) @(negedge clk); enable=0; @(negedge clk);
        if (rises!=10 || fv!==0) $fatal(1,"F/V ratio");

        check_frame(1,1,6,10,10,0,0,0);
        check_frame(1,1,7,11,11,0,0,0);
        check_frame(1,1,0,12,12,1,1,0);
        check_frame(0,0,0,99,12,1,0,0);
        check_frame(1,1,2,13,12,0,0,1); // gap
        check_frame(1,1,3,14,14,0,0,1);
        check_frame(1,1,4,15,15,0,0,1);
        check_frame(1,1,5,16,16,1,1,1);
        check_frame(1,0,6,17,16,0,0,2); // invalid frame
        check_frame(1,1,0,20,20,0,0,2);
        check_frame(1,1,1,21,21,0,0,2);
        check_frame(1,1,2,22,22,1,1,2);
        for (k=0;k<4;k=k+1) check_frame(0,0,0,99,22,1,0,2);
        for (k=0;k<8;k=k+1) check_frame(0,0,0,99,22,0,0,3);
        check_frame(1,1,4,24,24,0,0,3);
        check_frame(1,1,5,25,25,0,0,3);
        check_frame(1,1,6,26,26,1,1,3);
        incoming=0; push=1;
        while (sent<128) begin source_word=source_word+16'h39ad; @(negedge clk); end
        push=0;
        wait(received==128 && ready);
        repeat(8) @(negedge slow);
        if (busy<128 || samples<2 || received!=sent) $fatal(1,"backpressure / pairing");
        #1.23; arst_n=0; #0.001;
        if (rst_n!==0 || dst_n!==0) $fatal(1,"async reset");
        $display("PASS tb_common 10 reusable modules compiled, %0d mailbox transfers, %0d frame checks, reset/tick/qualification/ADC/FV/breaker",received,checks);
        $finish;
    end
    initial begin #40000; $fatal(1,"common library timeout"); end
endmodule
