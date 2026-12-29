`timescale 1ns/1ps
// Original 32-bit validation, before truncation, plus authority and atomicity.
module tb_config;
    import y044_pkg::*;
    reg clk=0,rst_n=0,remote=0,idle=1,permit_cmd=1,tick_us=0,en=0;
    reg [3:0] we=0;
    reg [11:0] addr=0;
    reg [31:0] wdata=0;
    always #5 clk=~clk;
    wire [31:0] rdata;
    wire [7:0] opcode;
    wire execute,configured,heartbeat,dirty;
    wire [15:0] invalid;
    config_t cfg,prior;
    reg [31:0] recipe[0:19];
    integer checks=0,n;
    control_regs #(.WATCHDOG_US(7)) dut(.status(32'd0),.faults(32'd0),.telemetry(2048'd0),.*);
    task automatic put(input [11:0] a,input [31:0] v,input [3:0] mask=15);
        begin
            addr=a; we=mask; wdata=v; en=1; @(negedge clk); en=0; we=0; #1;
        end
    endtask
    task automatic commit(input logic ok);
        begin
            prior=cfg;
            addr='h10; we=15; wdata=32'h59440001; en=1; #1;
            if(execute!==ok) $fatal(1,"wrong commit, invalid=%h",invalid);
            @(negedge clk); we=0; en=0; #1;
            if(!ok && cfg!==prior) $fatal(1,"active configuration corrupted");
            if(ok && (!configured || dirty)) $fatal(1,"did not commit");
            checks=checks+1;
        end
    endtask
    task automatic bad(input integer slot,input [31:0] value,input integer bit_no);
        begin
            put('h20+4*slot,value);
            if(!dirty || !invalid[bit_no]) $fatal(1,"accepted slot %0d value %h",slot,value);
            commit(0);
            put('h20+4*slot,recipe[slot]);
        end
    endtask
    // Exercise every accepted width with the period just below, exactly
    // at, and just above its allowable lower bound. No spare clock is
    // inserted between a width write and the following control command.
    integer base_checks;
    task automatic period_sweep;
        integer j;
        reg [31:0] limit;
        begin
            recipe[0]=TRAIN;
            for(j=0;j<20;j=j+1) put('h20+j*4,recipe[j]);
            for(j=0;j<=10000;j=j+1) begin
                limit=j*1000+500;
                if(limit<10000) limit=10000;
                put('h30,limit-1); put('h2c,j); commit(0);
                put('h30,limit); commit(1);
                if(cfg.width_ms!==j[13:0] || cfg.period_us!==limit)
                    $fatal(1,"period/width pairing %0d",j);
                put('h30,limit+1); commit(1);
            end
            // Byte writes, misalignment and changes while engaged must not
            // update the derived period limit either.
            put('h30,10000); put('h2c,1);
            put('h2c,10000,4'h7); put('h2d,10000);
            idle=0; put('h2c,10000); idle=1;
            commit(1);
            if(cfg.width_ms!=1 || cfg.period_us!=10000) $fatal(1,"rejected width write");
        end
    endtask
    initial begin
        repeat(5) @(negedge clk); rst_n=1; @(negedge clk);
        recipe[0]=0; recipe[1]=500; recipe[2]=200; recipe[3]=10;
        recipe[4]=0; recipe[5]=1; recipe[6]=620; recipe[7]=100;
        recipe[8]=5; recipe[9]=10; recipe[10]=10; recipe[11]=32'h20002000;
        recipe[12]=32768; recipe[13]=32768;
        for(n=14;n<20;n=n+1) recipe[n]=0;
        put('h20,0); put('h14,32'ha440fffe);
        for(n=1;n<20;n=n+1) put('h20+n*4,recipe[n]);
        if(!invalid[14]) $fatal(1,"shadow written without owner"); commit(0);
        put('h20,0,7); put('h21,0); commit(0);
        put('h20,0); commit(1);
        bad(0,3,0); bad(0,32'h80000000,0); bad(1,601,1); bad(1,66036,1);
        bad(2,40,2); bad(2,51,2); bad(2,1010,2); bad(3,10001,3);
        put('h2c,1); bad(2,1000,3); put('h2c,10);
        bad(4,1,4); bad(5,0,4); bad(6,500,5); bad(6,751,5); bad(7,301,6);
        bad(8,0,7); bad(8,11,7); bad(9,9,8); bad(9,51,8); bad(10,16,9);
        put('h24,199); bad(10,10,9); put('h24,500);
        bad(11,32'h40000000,10); bad(11,32'h00008000,10);
        bad(12,16383,11); bad(12,262144,11); bad(13,16383,12); bad(13,262144,12);
        bad(19,256,13); commit(1);
        put('h20,1); put('h30,9999); commit(0);
        put('h30,10000); commit(0);
        put('h30,10500); put('h34,0); commit(1);
        put('h2c,9); put('h30,10000); put('h34,'1); commit(1);
        put('h2c,0); put('h24,0); put('h48,0); put('h3c,0); commit(1);
        if(cfg.steps || cfg.oc_amps || cfg.width_ms) $fatal(1,"disabled setpoint");
        put('h20,2); put('h30,0); put('h34,1); put('h24,600); put('h2c,10000);
        put('h28,1000); put('h3c,300); put('h40,10); put('h44,50); put('h48,15);
        put('h38,750); put('h50,262143); put('h54,16384); put('h6c,'h80); commit(1);
        if(!cfg.offline[167] || cfg.offline[166:0]!=0 || cfg.mode!=2) $fatal(1,"channel order");
        idle=0; put('h24,2); commit(0);
        if(dirty) $fatal(1,"shadow changed during ARM");
        idle=1; put('h14,32'ha440ffff); put('h14,32'ha4400000);
        if(!heartbeat || dut.token!=0) $fatal(1,"token wrap");
        tick_us=1; repeat(8) @(negedge clk); tick_us=0;
        if(heartbeat || !dirty || !invalid[14]) $fatal(1,"watchdog did not invalidate");
        put('h14,32'ha4400001); commit(0);
        for(n=0;n<20;n=n+1) put('h20+n*4,recipe[n]); commit(1);
        remote=1; @(negedge clk); put('h14,32'ha4410012);
        if(!heartbeat || !dirty || !invalid[14]) $fatal(1,"owner transition"); commit(0);
        base_checks=checks;
        period_sweep();
        if(checks-base_checks!=30004) $fatal(1,"period coverage");
        $display("PASS tb_config %0d atomic commits or rejections, validation bits, thresholds, disabled commands, lease invalidation, %0d period limit checks",base_checks,checks-base_checks);
        $finish;
    end
    initial begin #1200000; $fatal(1,"timeout"); end
endmodule
