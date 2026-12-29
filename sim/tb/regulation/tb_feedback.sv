`timescale 1ns/1ps
module tb_feedback;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    reg [9:0] steps=500,ov_steps=650;
    reg [8:0] oc_amps=200;
    reg [3:0] uv_pct=5,trim_steps=5;
    reg [5:0] arc_us=10;
    reg [13:0] v_zero=8192,i_zero=8192;
    reg [17:0] v_gain=32768,i_gain=32768;
    reg [13:0] raw_v=5461,raw_i=1200;
    reg running=0,plateau=0,uv_enable=0;
    wire ov,oc,uv,sample;
    wire [15:0] v_q,i_q,peak_v,peak_i;
    wire [9:0] regulated;
    reg [6:0] div100=0;
    always @(posedge clk) div100<=(div100==99 ? 0 : div100+1'b1);
    wire adc_fresh=(div100==99);
    vi_monitor dut(.*);
    reg [9:0] iset=0,vset=0;
    wire tx_i,tx_v;
    threshold_tx #(.FS(500)) ti(clk,rst_n,rst_n,iset,tx_i);
    threshold_tx #(.FS(750)) tv(clk,rst_n,rst_n,vset,tx_v);
    reg [15:0] room=0;
    wire fv;
    threshold_tx #(.FS(65536),.WIDTH(16)) tr(clk,rst_n,rst_n,room,fv);
    integer ni=0,nv=0,nr=0,k,j;
    always @(posedge fv) nr=nr+1;
    always @(posedge tx_i) ni=ni+1;
    always @(posedge tx_v) nv=nv+1;
    task automatic pairs(input integer n);
        begin repeat(n) @(posedge sample); #1; end
    endtask
    initial begin
        #70; rst_n=1; pairs(3);
        if(regulated!=500 || ov || oc || uv || tx_i || tx_v) $fatal(1,"baseline");
        running=1; plateau=1; raw_v=5330; pairs(32);
        if(regulated!=501) $fatal(1,"up correction");
        pairs(160); if(regulated!=505) $fatal(1,"upper clamp");
        raw_v=5600; pairs(384); if(regulated!=495) $fatal(1,"lower clamp");
        raw_v=5461; pairs(64); if(regulated!=495) $fatal(1,"deadband");
        plateau=0; pairs(2); if(regulated!=500) $fatal(1,"trim did not restart clean");
        steps=600; plateau=1; pairs(64);
        if(regulated>600) $fatal(1,"120kV clamp");
        steps=500; plateau=0; raw_v=7500; pairs(1);
        if(!ov || peak_v!=60000) $fatal(1,"OV and peak");
        raw_v=14'h3fff; pairs(2);
        if(v_q!=0 || uv) $fatal(1,"negative saturation or early UV");
        uv_enable=1;
        for(k=1;k<=10;k=k+1) begin
            uv_pct=k;
            raw_v=((100-k)*8192)/150-1;
            pairs(1); if(!uv) $fatal(1,"UV threshold below %d",k);
            raw_v=((100-k)*8192)/150+2;
            pairs(1); if(uv) $fatal(1,"UV threshold above %d",k);
        end
        for(k=10;k<=50;k=k+1) begin
            arc_us=k; raw_i=4000;
            pairs(k-1); if(oc) $fatal(1,"early OC delay %d",k);
            pairs(1); if(!oc) $fatal(1,"late OC delay %d",k);
            raw_i=1000; pairs(1); if(oc) $fatal(1,"OC hold");
        end
        raw_i=14'h1fff; i_gain=262143; pairs(2);
        if(i_q!=65535) $fatal(1,"positive saturation");
        raw_v=14'h1fff; v_gain=262143; ov_steps=750; pairs(2);
        if(v_q!=65535 || !ov) $fatal(1,"lost full-scale OV");
        // Code +8191 can clip before the calibrated Q reading reaches
        // the threshold. Keep the displayed reading, still protect the input.
        running=0; uv_enable=0; v_gain=32768; i_gain=16384;
        oc_amps=300; arc_us=10; raw_v=8190; raw_i=8190; pairs(2);
        if(ov || oc || v_q!=65520 || i_q!=32760) $fatal(1,"near-rail false trip");
        raw_v=8191; raw_i=8191; pairs(1);
        if(!ov || oc || v_q!=65528 || i_q!=32764) $fatal(1,"raw positive-rail detection");
        raw_v=8190; pairs(8);
        if(ov || oc) $fatal(1,"rail flag alignment or early OC");
        pairs(1); if(!oc) $fatal(1,"missed 10th clipped current pair");
        raw_i=8190; pairs(2); if(oc) $fatal(1,"clipped current did not clear");
        wait(dut.pipe[4]); @(negedge clk); running=1; @(posedge clk); #1;
        if(peak_v!=65520 || peak_i!=32760) $fatal(1,"first running sample missing from peak");
        @(negedge clk); ni=0; nv=0; iset=300; vset=750; room=32768;
        repeat(100000) @(negedge clk);
        if(ni!=1200 || nv!=2000) $fatal(1,"F/V counts %d %d",ni,nv);
        if(nr!=1000) $fatal(1,"room half scale count %0d",nr);
        iset=0; vset=0; room=0; #50;
        if(tx_i || tx_v || fv) $fatal(1,"zero threshold light");
        $display("PASS tb_feedback trim/clamp/OV, ADC positive rails and peaks, 10 UV limits, 41 OC delays, F/V counts 1200 and 2000 per ms");
        $finish;
    end
    initial begin #5000000; $fatal(1,"timeout"); end
endmodule
