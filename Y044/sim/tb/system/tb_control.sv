`timescale 1ns/1ps
// Self-checking register-to-trigger integration test. 100 MHz, true us/ms.
// Only the long inhibit and mechanical dwell parameters are shortened here.
module tb_control;
    import y044_pkg::*;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    reg bus_en=0;
    reg [3:0] bus_we=0;
    reg [11:0] bus_addr=0;
    reg [31:0] bus_wdata=0;
    wire [31:0] bus_rdata;
    reg [5:0] trip_pins=0;
    reg ext_reset_n=1,ext_enable_n=1,ext_time_n=1;
    reg plc_ok_i=1,safety_ok_i=1,remote_i=0,power_fb_i=0;
    reg [4:0] h1_i=5'b10101,h2_i=5'b10101;
    reg link_ok=1,adc_ok=1;
    reg [167:0] loss=0;
    reg [31:0] link_errors=0,adc_errors=0;
    reg [8:0] link_seq=0;
    reg [13:0] raw_v=6554,raw_i=1638;
    wire link_fresh=dut.tick_us,adc_fresh=dut.tick_us;
    wire [167:0] triggers;
    wire reply,healthy,plc_enable_n,reset_light,ov_light,oc_light;
    wire power_on,red,yellow,green,buzzer,room_v_fv,room_i_fv;
    wire [3:0] coils;
    y044_control #(.REST_US(120),.GUARD_US(80),.RESET_US(10),.SETTLE_US(10),
        .ARM_US(200),.WATCHDOG_US(4000),.STABLE_US(4),.COIL_US(8),.FB_US(40)) dut(.*);
    integer checks=0,tok=0,id,fail_id,ntrip;
    realtime trip_time,worst_trip=0;
    reg [31:0] data;
    reg [167:0] before_drop;
    time start_t,drop_t,delay_t;
    task automatic require(input logic good,input string what);
        begin
            checks=checks+1;
            if(good!==1'b1) begin
                $display("time=%0t state=%d status=%h inhibit=%h faults=%h cfgerr=%h",
                    $time,dut.state,dut.status,dut.inhibit,dut.faults,dut.invalid);
                $fatal(1,"%s",what);
            end
        end
    endtask
    task automatic wr(input [11:0] a,input [31:0] d,input [3:0] be=15);
        begin
            @(negedge clk); bus_en=1; bus_we=be; bus_addr=a; bus_wdata=d;
            @(negedge clk); bus_en=0; bus_we=0;
        end
    endtask
    task automatic rd(input [11:0] a);
        begin
            @(negedge clk); bus_en=1; bus_we=0; bus_addr=a;
            @(negedge clk); data=bus_rdata; bus_en=0;
        end
    endtask
    task automatic command(input [7:0] op,input logic allow=1);
        begin
            wr('h10,32'h59440000|op);
            rd('h10);
            require(data[8]===allow && data[7:0]==op,"command acceptance");
        end
    endtask
    task automatic save_fault;
        integer fd,off;
        begin
            fd=$fopen("fault_dump.hex","w");
            require(fd!=0,"open offline dump");
            for(off=0;off<4096;off=off+4) if(off<112 || (off>=128 && off<384) || off>=2048) begin
                rd(off);
                $fdisplay(fd,"%03h %08h",off[11:0],data);
            end
            $fclose(fd);
        end
    endtask
    task automatic kick;
        begin tok=tok+1; wr('h14,32'ha4400000|tok); end
    endtask
    task automatic settings(input integer mode,input integer steps);
        integer n;
        begin
            wr('h20,mode); wr('h24,steps); wr('h28,50); wr('h2c,1);
            wr('h30,0); wr('h34,1); wr('h38,700); wr('h3c,250); wr('h40,5); wr('h44,10);
            wr('h48,0); wr('h4c,32'h20002000); wr('h50,32768); wr('h54,32768);
            for(n=0;n<6;n=n+1) wr('h58+4*n,0);
        end
    endtask
    task automatic clear_idle;
        begin
            command(CMD_CLEAR);
            require(reset_light,"missing optical reset");
            wait(!reset_light); #12000;
            require(dut.state==ST_IDLE && !dut.faults,"clear must reach idle only");
        end
    endtask
    task automatic fire;
        begin
            wait(dut.ready); command(CMD_ARM); command(CMD_START);
            wait(reply); #1;
        end
    endtask
    function automatic integer voltage(input [167:0] bitmap);
        integer p;
        begin
            voltage=0;
            for(p=1;p<=168;p=p+1)
                if(bitmap[p-1]) case(p)
                    1,84,85,168: voltage=voltage+200;
                    2,83,86,167: voltage=voltage+500;
                    default: voltage=voltage+1000;
                endcase
        end
    endfunction
    always @(negedge clk) if(rst_n) begin
        if((coils[0] && coils[1]) || (coils[2] && coils[3])) $fatal(1,"opposite coils energized together");
        if(!reply && triggers!==0) $fatal(1,"output while stopped");
        if((red+yellow+green)!=1) $fatal(1,"tower lamp arbitration");
        if((^triggers)===1'bx) $fatal(1,"X on PSM output");
    end
    initial begin #19000000; $fatal(1,"control timeout after %0d checks, state %d inhibit %h ready %d",checks,dut.state,dut.inhibit,dut.ready); end
    initial begin
        repeat(10) @(negedge clk); rst_n=1; #300;
        rd(0); require(data===32'h59303434,"identity");
        command(CMD_ON,0);
        command(CMD_ARM,0);
        wr('h14,32'ha4410001); require(!dut.heartbeat,"wrong owner heartbeat");
        kick();
        command(CMD_COMMIT,0);
        settings(SINGLE,600);
        wr('h24,32'h00010258); command(CMD_COMMIT,0);
        wr('h24,600); wr('h28,55); command(CMD_COMMIT,0);
        wr('h28,50); wr('h3c,301); command(CMD_COMMIT,0);
        wr('h3c,250); command(CMD_COMMIT);
        wr('h10,32'h59440010,3); require(!power_on,"partial command accepted");
        command(CMD_ON);
        power_fb_i=1;
        #7000;
        command(CMD_ARM,0);
        h1_i[3]=1; #80; command(CMD_CLOSE1,0);
        h1_i[3]=0; #80; command(CMD_CLOSE1);
        require(coils==1,"wrong H1 closure");
        h1_i[1]=1; #9000;
        require(coils==0,"coil did not terminate");
        h2_i[0]=0; #80; command(CMD_CLOSE2,0);
        h2_i[0]=1; #80; command(CMD_CLOSE2);
        require(coils==4,"wrong H2 closure");
        h2_i[1]=1; #15000;
        command(CMD_ARM,0); // power-up rest still running
        wait(dut.ready);
        require(green && healthy && !plc_enable_n,"ready handshake");
        command(CMD_START,0);
        command(CMD_ARM);
        wr('h24,400); command(CMD_COMMIT,0);
        require(dut.cfg.steps==600 && !dut.dirty,"configuration changed during ARM");
        fork
            begin command(CMD_START); end
            begin @(posedge reply); start_t=$time; end
        join
        #49000; require(voltage(triggers)<120000,"rise too short");
        #2000; require(voltage(triggers)==120000 && dut.plateau,"rise did not settle");
        #35000;
        before_drop=triggers; fail_id=-1;
        for(id=2;id<42;id=id+1) if(triggers[id]) fail_id=id;
        require(fail_id>=0,"no coarse module selected");
        drop_t=$time; loss[fail_id]=1;
        wait(triggers!=before_drop && voltage(triggers)==120000);
        delay_t=$time-drop_t;
        require(delay_t<20000 && !triggers[fail_id],"20us substitution");
        loss[fail_id]=0;
        #5000; require(!triggers[fail_id] && dut.changes==1,"quarantine was not sticky");
        @(negedge reply);
        require($time-start_t==1000000,"single pulse width");
        #30; require(!triggers,"single pulse did not stop");
        rd('hb0); require(data[31] && data[25:16]==512,"trace not frozen/full");
        rd('h800); require(data=={16'd52432,16'd13104},"calibration or trace read");
        command(CMD_ARM,0);
        clear_idle();
        require(dut.rest_left!=0,"reset bypassed rest");
        kick();
        fire(); #65000;
        // Capture even a sub-cycle optical fault.
        drop_t=$time; trip_pins[3]=1; #3; trip_pins[3]=0;
        @(negedge reply);
        require($time-drop_t<10000,"arc trip exceeded 10us");
        #60; require(dut.faults[3] && red && buzzer && !healthy && !triggers,"arc not latched");
        rd('h108); require(data!=0,"first fault snapshot empty");
        save_fault();
        command(CMD_ACK); require(!buzzer && red,"silence altered trip latch");
        trip_pins[0]=1; command(CMD_CLEAR); #23000;
        require(dut.state==ST_FAULT && dut.faults[0],"cleared into live fault");
        trip_pins[0]=0;
        ext_reset_n=0; #1200; require(reset_light,"external clear failed");
        #24000; require(dut.state==ST_IDLE && !reset_light && !reply,"held reset retriggered");
        ext_reset_n=1; #200;
        // A 200 V failure is recoverable when an exact residue is still available.
        wr('h24,598); command(CMD_COMMIT); kick(); fire(); #90000;
        require(triggers[0] && voltage(triggers)==119600,"three fine cells");
        loss[0]=1; #4000;
        require(reply && !triggers[0] && voltage(triggers)==119600,"200 V substitution");
        command(CMD_STOP); loss=0; clear_idle();
        // Four fine cells are all needed for 119800 V. Never round upwards.
        wr('h24,599); command(CMD_COMMIT); fire(); #90000;
        loss[0]=1; #3000;
        require(dut.faults[14] && triggers==0 && !reply,"missing fine cell was not fatal");
        loss=0; clear_idle(); kick();
        settings(EXTERNAL,600); command(CMD_COMMIT);
        ext_enable_n=0; ext_time_n=0;
        wait(dut.ready); command(CMD_ARM); #10000;
        require(!reply,"stale external high fired on arm");
        ext_time_n=1; #200;
        ext_enable_n=1; ext_time_n=0; #200;
        require(!reply,"external time without enable");
        ext_enable_n=0; @(posedge reply); start_t=$time; #100;
        require(reply,"external AND did not start");
        #60900; @(negedge clk); ext_enable_n=1; @(negedge reply);
        require($time-start_t==61030,"external gate/reply width mismatch");
        #90;
        require(!reply && !triggers,"external release did not shut down");
        ext_time_n=1;
        settings(SINGLE,600); command(CMD_COMMIT);
        fire(); #75000; raw_v=5500;
        #4000; require(reply,"early UV before guard");
        #3500; require(dut.faults[17] && !reply,"UV missing after guard");
        raw_v=6554; clear_idle(); kick();
        fire(); #56000; raw_i=5000;
        #8000; require(reply,"early ADC OC");
        #4000; require(!reply && dut.faults[16],"ADC OC timeout");
        raw_i=1638; clear_idle(); kick();
        fire(); #58000; link_ok=0; #70;
        require(!reply && dut.faults[11],"link loss not latched");
        link_ok=1; clear_idle();
        fire(); #58000; adc_ok=0; #70;
        require(!reply && dut.faults[12],"ADC loss not latched");
        require(!room_v_fv && !room_i_fv,"stale F/V monitor signal");
        adc_ok=1; clear_idle(); kick();
        fire(); #58000; plc_ok_i=0; #100;
        require(!reply && dut.faults[6],"PLC interlock");
        plc_ok_i=1; clear_idle();
        fire(); #58000; h2_i[3]=1; #100;
        require(!reply && dut.faults[10],"earth switch interlock");
        h2_i[3]=0; clear_idle(); kick();
        fire(); #58000; command(CMD_STOP);
        require(!reply && !triggers && dut.rest_left!=0,"STOP failed");
        wait(dut.u_seq.rest_left!=0 && dut.supervised);
        trip_pins[4]=1; #50; trip_pins[4]=0; #80;
        require(dut.faults[4] && buzzer && red,"idle trip not annunciated");
        clear_idle();
        for(ntrip=0;ntrip<6;ntrip=ntrip+1) begin
            kick(); fire(); #62000; #(ntrip*1.7);
            trip_time=$realtime; trip_pins[ntrip]=1; #2.6; trip_pins[ntrip]=0;
            @(negedge reply); #0.001;
            if($realtime-trip_time>worst_trip) worst_trip=$realtime-trip_time;
            require($realtime-trip_time<10000 && triggers===0 && dut.faults[ntrip],"hard fault cutoff");
            clear_idle();
        end
        kick(); fire(); #64000; raw_v=8000; #2000;
        require(!reply && dut.faults[15],"digital overvoltage"); raw_v=6554; clear_idle();
        wait(dut.ready); command(CMD_ARM);
        remote_i=1; #150;
        require(dut.faults[13] && !power_on && !reply,"owner changed during ARM");
        remote_i=0; power_fb_i=0; #100; kick(); clear_idle();
        require(dut.dirty && dut.invalid[14],"old owner's settings still valid");
        command(CMD_COMMIT,0);
        settings(SINGLE,600); command(CMD_COMMIT);
        command(CMD_ON); #45000;
        require(!power_on && dut.faults[21],"supply feedback timeout");
        clear_idle();
        command(CMD_ON); power_fb_i=1; kick();
        // Same token cannot extend the hardware lease.
        #3100000; wr('h14,32'ha4400000|tok); #950000;
        require(!dut.heartbeat && !power_on && dut.faults[13],"heartbeat replay");
        $display("PASS tb_control %0d checks, 120kV substitution %0d ns, six hard trips max %.3f ns, faults/rest/trace",checks,delay_t,worst_trip);
        $finish;
    end
endmodule
