`timescale 1ns/1ps
// Exercise the actual top-level, block design and PS7 VIP in ModelSim.
// All drives terminate in this testbench. The boot interlock stays at 300 s.
module tb_ps;
    reg ps_clk=0,porb=0,srstb=0,tx_clock=0,adc_clock=0;
    always #15 ps_clk=~ps_clk;
    always #5.001 tx_clock=~tx_clock;
    initial begin #1.22; forever #2.5 adc_clock=~adc_clock; end
    wire FIXED_IO_ps_clk=ps_clk;
    wire FIXED_IO_ps_porb=porb;
    wire FIXED_IO_ps_srstb=srstb;
    wire [14:0] DDR_addr;
    wire [2:0] DDR_ba;
    wire DDR_cas_n,DDR_ck_n,DDR_ck_p,DDR_cke,DDR_cs_n;
    wire [3:0] DDR_dm,DDR_dqs_n,DDR_dqs_p;
    wire [31:0] DDR_dq;
    wire DDR_odt,DDR_ras_n,DDR_reset_n,DDR_we_n;
    wire FIXED_IO_ddr_vrn,FIXED_IO_ddr_vrp;
    wire [53:0] FIXED_IO_mio;
    wire lan2_clk,xt21_fiber_rx;
    wire [2:0] lan2_d;
    wire cs_n,sclk,sel,pden;
    reg [167:0] dark=0;
    wire [45:0] ap3_tx,ap4_tx,ap5_tx,ap6_tx;
    wire [11:1] ap7_tx;
    reg [22:12] ap7_rx_n=11'b11100000111;
    wire xs10_6_close1,xs10_7_open1,xs11_6_close2,xs11_7_open2;
    wire xs12_1_red,xs12_2_green,xs12_3_power,xs12_6_yellow,xs12_7_buzzer;
    wire plc_enable_n,room_v_fv,room_i_fv;
    y044_a5 feedback(tx_clock,srstb,{4'hf,dark[41:0]},{4'hf,dark[83:42]},
                {4'hf,dark[125:84]},{4'hf,dark[167:126]},lan2_clk,lan2_d);
    y044_a3 adc(adc_clock,srstb,1'b0,cs_n,sclk,sel,pden,xt21_fiber_rx);
    y044_a4 dut(
        .xs12_4_dev2_ok(1'b1),.xs12_8_power_fb(xs12_3_power),.xs12_9_earth2(1'b0),
        .xs13_1_closed1(1'b0),.xs13_2_remote1(1'b1),.xs13_3_earth1(1'b0),
        .xs13_4_remote2(1'b1),.xs13_6_closed2(1'b0),.xs13_7_work1(1'b1),
        .xs13_8_dev1_ok(1'b1),.xs13_9_work2(1'b1),
        .safety_chain_ok(1'b1),.plc_ok(1'b1),.total_fault(1'b0),.remote_select(1'b0),.*);

    `define VIP dut.u_ps.y044_ps_i.ps.inst
    integer writes=0,reads=0;
    task automatic put(input [11:0] off,input [31:0] value);
        reg [1:0] resp;
        begin
            `VIP.write_data(32'h40000000+off,4,value,resp);
            if(resp!==0) $fatal(1,"PS GP0 write failure off=%h resp=%h",off,resp);
            writes=writes+1;
        end
    endtask
    task automatic check(input [11:0] off,input [31:0] expected,input [31:0] mask='1);
        reg [1:0] resp;
        reg [1023:0] data;
        begin
            `VIP.read_data(32'h40000000+off,4,data,resp);
            if(resp!==0 || (data[31:0]&mask)!==(expected&mask))
                $fatal(1,"PS GP0 read off=%h expected=%h mask=%h got=%h response=%h",off,expected,mask,data[31:0],resp);
            reads=reads+1;
        end
    endtask

    import "DPI-C" context task y044_network_test(output int error_line,requests,transactions);
    export "DPI-C" task y044_gp_read;
    export "DPI-C" task y044_gp_write;
    task automatic y044_gp_read(input int unsigned off,output int unsigned value);
        reg [1:0] resp;
        reg [1023:0] bus;
        begin
            if(off>=4096 || off[1:0]!=0) $fatal(1,"DPI invalid read");
            `VIP.read_data(32'h40000000+off,4,bus,resp);
            if(resp!==0 || (^bus[31:0])===1'bx) $fatal(1,"DPI read failure %h",off);
            reads=reads+1;
            value=bus[31:0];
        end
    endtask
    task automatic y044_gp_write(input int unsigned off,input int unsigned value);
        begin
            if(off>=4096 || off[1:0]!=0) $fatal(1,"DPI invalid write");
            put(off[11:0],value);
        end
    endtask
    int bad_line,frames,transactions,before_io;
    always @(negedge dut.ctrl_clk) if(srstb && $time>1000) begin
        if({ap3_tx,ap4_tx,ap5_tx,ap6_tx,ap7_tx[6],xs10_6_close1,xs10_7_open1,
            xs11_6_close2,xs11_7_open2}!==0) $fatal(1,"unintended action during startup");
    end
    initial begin #200000; $fatal(1,"PS7 VIP timeout reads=%0d writes=%0d",reads,writes); end
    integer i;
    reg [31:0] cfg[0:19];
    realtime t0;
    initial begin
        #310; porb=1; #200; srstb=1; #450;
        `VIP.fpga_soft_reset(32'hf);
        #600;
        if(dut.ctrl_reset_n!==0 || dut.fast_reset_n!==0 || xs12_3_power!==0) $fatal(1,"PS reset assertion");
        `VIP.fpga_soft_reset(0);
        wait(dut.u_pl.rst_n && dut.u_pl.fast_rst_n);
        @(posedge dut.ctrl_clk); t0=$realtime;
        repeat(10) @(posedge dut.ctrl_clk);
        if($realtime-t0!=100.0) $fatal(1,"unexpected FCLK0 period");
        @(posedge dut.fast_clk); t0=$realtime;
        repeat(10) @(posedge dut.fast_clk);
        if($realtime-t0!=50.0) $fatal(1,"unexpected FCLK1 period");
        #10000;
        check('h000,32'h59303434); check('h004,32'h00010000);
        check('h178,300000000); check('h17c,1000000);
        check('h008,'h700,'h7ff);
        put('h14,32'ha4401234); check('h14,'h1234);
        cfg[0]=0; cfg[1]=501; cfg[2]=100; cfg[3]=10; cfg[4]=0; cfg[5]=1;
        cfg[6]=620; cfg[7]=220; cfg[8]=5; cfg[9]=10; cfg[10]=1;
        cfg[11]=32'h20002000; cfg[12]=32768; cfg[13]=32768;
        for(i=14;i<20;i=i+1) cfg[i]=0;
        for(i=0;i<20;i=i+1) begin put('h20+4*i,cfg[i]); check('h20+4*i,cfg[i]); end
        check('h18,0);
        put('h10,32'h59440001); check('h10,32'h00010101); check('h160,501);
        put('h10,32'h59440002); check('h10,32'h00020002);
        dark[0]=1; dark[167]=1;
        #3500; check('hc0,1); check('hd4,'h80);
        put('h10,32'h59440010); check('h10,32'h00030110);
        if(xs12_3_power!==1) $fatal(1,"missing simulated power request");
        `VIP.fpga_soft_reset(32'hf); #1600;
        if(dut.ctrl_reset_n!==0 || dut.fast_reset_n!==0 || xs12_3_power!==0 || plc_enable_n!==1)
            $fatal(1,"soft reset did not withdraw the request");
        `VIP.fpga_soft_reset(0);
        wait(dut.u_pl.rst_n && dut.u_pl.fast_rst_n);
        #11000; check('h008,'h700,'h7ff); check('h10,0); check('h14,0); check('h160,0);
        check('hc0,1); check('hd4,'h80);
        before_io=reads+writes;
        y044_network_test(bad_line,frames,transactions);
        if(bad_line!=0 || frames<30 || transactions<100 || transactions!=reads+writes-before_io)
            $fatal(1,"DPI parser mismatch at net_dpi.c line %0d, frames=%0d accesses=%0d",bad_line,frames,transactions);
        if(xs12_3_power!==0 || xs12_1_red!==0) $fatal(1,"OFF failed after DPI test");
        $display("PASS tb_ps A4 top + PS7 VIP + A3/A5, FCLKs and reset, C parser via DPI %0d frames %0d accesses, total %0d writes %0d reads",frames,transactions,writes,reads);
        $finish;
    end
    `undef VIP
endmodule
