`timescale 1ns/1ps
module tb_monitor;
    reg clk=0,rst_n=0,clear=0,running=0,qualified=0,fresh=0;
    always #5 clk=~clk;
    reg [167:0] loss='1,selected=0,offline=0;
    reg [9:0] target=600;
    wire [167:0] quarantine,blocked;
    wire [31:0] changes;
    wire [7:0] available_kv;
    wire [2:0] available_fine;
    wire feasible;
    psm_monitor dut(.*);
    task automatic snap;
        begin fresh=1; @(negedge clk); fresh=0; repeat(6) @(negedge clk); end
    endtask
    integer k;
    initial begin
        repeat(4) @(negedge clk); rst_n=1; snap();
        if(available_kv!==162 || available_fine!==4 || !feasible || |quarantine) $fatal(1,"initial capacity");
        running=1; selected[2]=1; selected[3]=1; snap();
        if(|quarantine) $fatal(1,"cold dark guard");
        loss=0; loss[5]=1; snap(); // unproved dark spare
        loss[6]=1; repeat(10) @(negedge clk);
        if(quarantine) $fatal(1,"processed stale data");
        snap();
        if(!quarantine[6] || quarantine[5] || changes!=0) $fatal(1,"standby transition");
        loss[2]=1; snap();
        if(!blocked[2] || !blocked[5] || changes!=1 || !feasible) $fatal(1,"dark spare not excluded during replacement");
        loss=0; snap(); running=0; snap();
        if(!blocked[2] || !blocked[5] || !blocked[6] || available_kv!=159) $fatal(1,"quarantine not sticky");
        clear=1; snap(); clear=0; running=1; loss='1; snap();
        if(|quarantine) $fatal(1,"unwitnessed dark at startup");
        qualified=1; snap();
        if(!(&quarantine) || feasible || available_kv!=0 || available_fine!=0) $fatal(1,"one-second qualification");
        clear=1; running=0; qualified=0; snap(); clear=0;
        target=599; offline[167]=1; snap();
        if(feasible || available_fine!=3) $fatal(1,"missing fine granularity");
        target=600; offline=0;
        for(k=2;k<42;k=k+1) offline[k]=1;
        offline[42]=1; offline[43]=1; snap();
        if(!feasible || available_kv!=120) $fatal(1,"last pair");
        offline[44]=1; snap(); if(feasible || available_kv!=119) $fatal(1,"insufficient capacity");
        $display("PASS tb_monitor startup guard, witnessed loss, dark spare exclusion, quarantine, exact capacity limits");
        $finish;
    end
    initial begin #5000; $fatal(1,"timeout"); end
endmodule
