`timescale 1ns/1ps
// Independent A5 clock, 155M-class sample path, real frame parsers, all
// controller stages and the four 46-way connectors. No PS IP model needed.
module tb_system #(parameter integer BREAK_TEST=0);
    reg ctrl_clk=0,fast_clk=0,tx_clk=0,adc_clk=0,rst_n=0;
    always #5 ctrl_clk=~ctrl_clk;
    always #2.5 fast_clk=~fast_clk;
    always #5.001 tx_clk=~tx_clk;
    initial begin #1.2; forever #2.5 adc_clk=~adc_clk; end
    reg [167:0] dark=0;
    reg stop_lan=0,unplug=0,bit_a5=0,bit_a3=0,chain_ok=1,remote=0;
    reg [13:0] adc_v=6554,adc_i=1638;
    wire lan2_clk;
    wire [2:0] lan2_d;
    y044_a5 a5(tx_clk,rst_n,{4'hf,dark[41:0]},{4'hf,dark[83:42]},
               {4'hf,dark[125:84]},{4'hf,dark[167:126]},lan2_clk,lan2_d);
    // Actual A3 top, with a one-conversion-latency behavioural ADC at U42.
    wire fiber,cs_n,sclk,sel,pden;
    reg miso=0;
    reg [13:0] converted=0,pending=0;
    integer edge_n=0;
    y044_a3 a3(adc_clk,rst_n,miso,cs_n,sclk,sel,pden,fiber);
    always @(negedge cs_n) if(rst_n) begin
        pending=sel ? adc_v : adc_i;
        edge_n=0; miso<=#12 converted[13];
    end
    always @(negedge sclk) if(!cs_n) begin
        edge_n=edge_n+1;
        if(edge_n<14) miso<=#9 converted[13-edge_n];
        else miso<=#9 0;
    end
    always @(posedge cs_n) if(rst_n) begin
        if(edge_n!=16 || pden) $fatal(1,"invalid ADC command");
        converted=pending;
    end
    reg regbus_en=0;
    reg [3:0] regbus_we=0;
    reg [11:0] regbus_addr=0;
    reg [31:0] regbus_din=0;
    wire [31:0] regbus_dout;
    wire [45:0] b0,b1,b2,b3;
    reg [22:12] optics=11'b11100000111; // spare inputs dark, reset/enable/timing inactive
    wire [11:1] light;
    wire pwr,plc_n,r,g,y,bz,c1,o1,c2,o2,room_v_fv,room_i_fv;
`ifdef Y044_MAPPED
    // Unmodified routed production netlist, including 300 s boot inhibit.
    y044_pl a4(
`else
    y044_pl #(.REST_US(20),.GUARD_US(75),.STABLE_US(5)) a4(
`endif
        .ctrl_clk(ctrl_clk),.fast_clk(fast_clk),.fast_reset_n(rst_n),
        .regbus_en(regbus_en),.regbus_rst(!rst_n),.ctrl_reset_n(rst_n),
        .regbus_addr(regbus_addr),.regbus_we(regbus_we),.regbus_din(regbus_din),
        .regbus_dout(regbus_dout),.lan2_clk(lan2_clk && !stop_lan),
        .lan2_d(lan2_d ^ {2'd0,bit_a5}),.xt21_fiber_rx(!unplug && (fiber ^ bit_a3)),
        .ap3_tx(b0),.ap4_tx(b1),.ap5_tx(b2),.ap6_tx(b3),.ap7_rx_n(optics),.ap7_tx(light),
        .xs10_6_close1(c1),.xs10_7_open1(o1),.xs11_6_close2(c2),.xs11_7_open2(o2),
        .xs12_1_red(r),.xs12_2_green(g),.xs12_3_power(pwr),.xs12_6_yellow(y),.xs12_7_buzzer(bz),
        .xs12_4_dev2_ok(1'b1),.xs12_8_power_fb(pwr),.xs12_9_earth2(1'b0),
        .xs13_1_closed1(1'b1),.xs13_2_remote1(1'b1),.xs13_3_earth1(1'b0),
        .xs13_4_remote2(1'b1),.xs13_6_closed2(1'b1),.xs13_7_work1(1'b1),
        .xs13_8_dev1_ok(1'b1),.xs13_9_work2(1'b1),
        .safety_chain_ok(chain_ok),.plc_ok(1'b1),.total_fault(1'b0),
        .remote_select(remote),.plc_enable_n(plc_n),.room_v_fv(room_v_fv),.room_i_fv(room_i_fv));
    wire [167:0] lit={b3[41:0],b2[41:0],b1[41:0],b0[41:0]};
    function automatic integer volts(input [167:0] vec);
        integer n;
        begin
            volts=0;
            for(n=1;n<=168;n=n+1) if(vec[n-1]) case(n)
                1,84,85,168: volts=volts+200;
                2,83,86,167: volts=volts+500;
                default: volts=volts+1000;
            endcase
        end
    endfunction
    task automatic write(input [11:0] a,input [31:0] d);
        begin
            @(negedge ctrl_clk); regbus_en=1; regbus_we=15; regbus_addr=a; regbus_din=d;
            @(negedge ctrl_clk); regbus_en=0; regbus_we=0;
        end
    endtask
    task automatic check_reg(input [11:0] a,input [31:0] value,input [31:0] mask='1);
        begin
            @(negedge ctrl_clk); regbus_en=1; regbus_we=0; regbus_addr=a;
            @(negedge ctrl_clk); regbus_en=0;
            if((regbus_dout&mask)!==(value&mask))
                $fatal(1,"reg %h read %h expected %h mask %h",a,regbus_dout,value,mask);
        end
    endtask
    integer n,k,idx;
    time start_t,slowest;
    reg [167:0] mask;
    task automatic fail_channel(input integer index);
        begin
            if(!lit[index]) $fatal(1,"attempted to fail a standby cell %d",index+1);
            start_t=$time;
            dark[index]=1;
            wait(!lit[index]);
            while(volts(lit)!=120000) begin
                @(negedge ctrl_clk);
                if(!light[6] || $time-start_t>=20000) $fatal(1,"late replacement or trip on channel %d",index+1);
            end
            if($time-start_t>slowest) slowest=$time-start_t;
            if((lit & dark)!=0 || $time-start_t>=20000) $fatal(1,"bad replacement");
        end
    endtask
    always @(negedge ctrl_clk) if(rst_n) begin
        if({b0[45:42],b1[45:42],b2[45:42],b3[45:42],light[9:7],light[1]}!==0)
            $fatal(1,"spare output on");
        if((^lit)===1'bx || (lit!=0 && volts(lit)>120000)) $fatal(1,"unknown or excess PSM command");
        if(!light[6] && lit!=0) $fatal(1,"timing response mismatch");
    end
    initial begin #(BREAK_TEST ? 26000000 : 2000000); $fatal(1,"system timeout"); end
`ifndef Y044_MAPPED
    // Second entry point. Corrupt the actual transports between the cabinets
    // or change the ADC model at the input of its conversion. Never force an
    // internal link-valid signal or modify any state in the unit under test.
    reg hold_dark=0;
    always @(negedge ctrl_clk) if(hold_dark && (light[6]!==0 || lit!==0))
        $fatal(1,"automatic restart after an interruption");
    task automatic interrupted;
        integer c,code,deadline,f;
        reg [31:0] prev_err;
        realtime began,delay_ns;
        begin
            f=$fopen("interruptions.csv","w");
            if(f==0) $fatal(1,"open interruption report");
            $fdisplay(f,"case_id,fault_bit,delay_ns,test_limit_ns");
            for(c=0;c<9;c=c+1) begin
                wait(g); hold_dark=0;
                write('h10,32'h59440002); write('h10,32'h59440003);
                wait(light[6]); #90000;
                if(volts(lit)!=120000 || !light[4]) $fatal(1,"case %d preconditions",c);
                prev_err=(c==0 || c==2) ? a4.link_errors : a4.adc_errors;
                case(c)
                    0: begin @(negedge lan2_clk); #1; stop_lan=1; code=11; deadline=5250; end
                    1: begin unplug=1; code=12; deadline=3200; end
                    2: begin
                        // Change a single bit in a LAN2 payload for one beat.
                        wait(a5.u_feedback.slot==30 && !lan2_clk); #1;
                        bit_a5=1; code=11; deadline=1600;
                    end
                    3: begin
                        // Change both chips of one Manchester data bit. The
                        // pair is still legal and must fail the CRC check.
                        wait(a3.u_tx.t==61); #0.01;
                        bit_a3=1; code=12; deadline=1300;
                    end
                    4: begin adc_v=8000; code=15; deadline=4000; end
                    5: begin adc_i=5000; code=16; deadline=13500; end
                    6: begin adc_v=5600; code=17; deadline=4000; end
                    7: begin chain_ok=0; code=7; deadline=100; end
                    default: begin remote=1; code=13; deadline=100; end
                endcase
                began=$realtime;
                if(c==2) begin @(negedge lan2_clk); #1; bit_a5=0; end
                if(c==3) begin repeat(4) @(posedge adc_clk); #0.01; bit_a3=0; end
                while(light[6]===1 && $realtime-began<=deadline) @(negedge ctrl_clk);
                delay_ns=$realtime-began;
                if(delay_ns>deadline || lit!==0 || light[6]!==0 || light[4]!==0 || !r || !bz || !plc_n)
                    $fatal(1,"case %d did not shut down within test budget. elapsed %0.3f ns, bits %h",c,delay_ns,a4.u_control.faults);
                hold_dark=1;
                check_reg('h00c,1<<code);
                check_reg('h0bc,1<<code);
                $fdisplay(f,"%0d,%0d,%0.3f,%0d",c,code,delay_ns,deadline);
                if(c<=3 && ((c==0 || c==2) ? a4.link_errors : a4.adc_errors)==prev_err)
                    $fatal(1,"case %d missing error counter",c);
                if(c==2 && a4.loss!==0) $fatal(1,"accepted corrupt A5 map");
                if(c==3 && {a4.raw_v,a4.raw_i}!=={14'd6554,14'd1638}) $fatal(1,"accepted corrupt A3 data");
                stop_lan=0; unplug=0; adc_v=6554; adc_i=1638; chain_ok=1; remote=0;
                #21000;
                check_reg('h008,'h305,'h307); // two live links, fault remains latched
                write('h10,32'h59440002); check_reg('h10,2,'h1ff);
                write('h10,32'h59440003); check_reg('h10,3,'h1ff);
                if(c>=7 && pwr!==0) $fatal(1,"power request after chain or owner lost");
                if(c<8) begin
                    write('h10,32'h59440005);
                    wait(light[5]); wait(!light[5]); #1015000;
                    check_reg('h00c,0); check_reg('h008,0,7);
                    if(c==7) write('h10,32'h59440010);
                end
            end
            $fclose(f);
            $display("PASS tb_disconnect 9 live interruptions, 2 unplug/clock, 2 corrupt frames, 3 serial ADC trips, safety and owner, no restart");
        end
    endtask
`endif
    initial begin
        slowest=0; #370; rst_n=1; #9000;
        check_reg('h000,32'h59303434);
        check_reg('h008,'h300,'h300);
        check_reg('h090,{16'd6554,16'd1638});
        write('h14,32'ha4400001);
        write('h20,0); write('h24,600); write('h28,50); write('h2c,1);
        write('h30,0); write('h34,1); write('h38,700); write('h3c,220);
        write('h40,5); write('h44,10); write('h48,0); write('h4c,32'h20002000);
        write('h50,32768); write('h54,32768);
        for(n=0;n<6;n=n+1) write('h58+n*4,0);
        write('h10,32'h59440001); write('h10,32'h59440010);
`ifdef Y044_MAPPED
        #6000;
        check_reg('h178,300000000); check_reg('h17c,1000000);
        check_reg('h008,32'h00008798,32'h000087ff); // feedback, rest, links, power, watchdog and config
        check_reg('h094,{16'd52432,16'd13104});
        check_reg('h160,600);
        if(!pwr || !y || g || r || bz || plc_n) $fatal(1,"mapped preliminary permits");
        write('h10,32'h59440002); check_reg('h010,32'h00030002);
        dark[167]=1; dark[0]=1; #3400;
        check_reg('hc0,1); check_reg('hd4,'h80);
        optics[18]=1; #3; optics[18]=0; #90;
        check_reg('h080,8,63);
        if(!r || lit!==0 || light[6] || !plc_n) $fatal(1,"mapped protective shutdown");
        write('h10,32'h59440011); #200;
        if(pwr || room_v_fv || room_i_fv || light[11:10]!=0) $fatal(1,"mapped OFF");
        $display("PASS tb_mapped three routed PL netlists, ADC and LAN2, 300s inhibit checked at startup, no actuation, optical fault");
`else
        if(BREAK_TEST) begin
            interrupted();
            $finish;
        end
        wait(g); write('h10,32'h59440002); write('h10,32'h59440003);
        wait(light[6]); #82000;
        if(volts(lit)!=120000 || !light[4] || plc_n) $fatal(1,"incorrect nominal output");
        fail_channel(1);          // first 500 V cell replaced with another 500 V cell
        fail_channel(166);        // last remaining pair
        // Drop 41 active 1 kV cells, sweeping the A5 frame phase.
        for(n=0;n<41;n=n+1) begin
            #(n*37+31); idx=-1;
            for(k=2;k<42;k=k+1) begin
                if(lit[k] && idx<0) idx=k;
                if(lit[k+40] && idx<0) idx=k+40;
                if(lit[k+84] && idx<0) idx=k+84;
                if(lit[k+124] && idx<0) idx=k+124;
            end
            if(idx<0) $fatal(1,"no coarse cell");
            fail_channel(idx);
        end
        if(a4.u_control.changes!=43) $fatal(1,"wrong quarantine count");
        mask=lit;
        // With all remaining capacity in use, one more outage must trip.
        idx=-1;
        for(k=2;k<42;k=k+1) if(mask[k]) idx=k;
        if(idx<0) idx=126;
        dark[idx]=1;
        #5000;
        if(lit!==0 || light[4] || light[6] || !r || !bz || !a4.u_control.faults[14])
            $fatal(1,"inadequate capacity did not latch");
        $display("PASS tb_system A3 optical + A5 LAN2 + A4 PSM, 43 substitutions, max observed %0d ns, exhaustion trip",slowest);
`endif
        $finish;
    end
endmodule
