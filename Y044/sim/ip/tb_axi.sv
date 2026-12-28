`timescale 1ns/1ps
// AXI3 GP0 bus master -> generated protocol converter and AXI BRAM controller
// functional netlists -> Y044 controller. Only the PS master is a test driver.
module tb_axi;
    reg clk=0, reset_n=0;
    always #5 clk=~clk;
    reg [31:0] aw=0, ar=0, wd=0;
    reg [3:0] be=0;
    reg wv=0, awv=0, arv=0, br=0, rr=0;
    wire wr, awr, arr, bv, rv, last;
    wire [1:0] resp, bresp;
    wire [11:0] rid,bid;
    wire [31:0] rd;
    wire [31:0] ma,mr,mwd,mrd;
    wire [2:0] wap,rap;
    wire [3:0] mwe;
    wire mawv,mawr,mwv,mwr,mbv,mbr,marv,marr,mrv,mrr;
    wire [1:0] mresp,mbresp;
    y044_ps_bridge_0 bridge(
        .aclk(clk),.aresetn(reset_n),
        .s_axi_awid(12'h7c9),.s_axi_awaddr(aw),.s_axi_awlen(4'd0),.s_axi_awsize(3'd2),
        .s_axi_awburst(2'b01),.s_axi_awlock(2'b0),.s_axi_awcache(4'd0),.s_axi_awprot(3'b0),
        .s_axi_awqos(4'd0),.s_axi_awvalid(awv),.s_axi_awready(awr),.s_axi_wid(12'h7c9),
        .s_axi_wdata(wd),.s_axi_wstrb(be),.s_axi_wlast(1'b1),.s_axi_wvalid(wv),.s_axi_wready(wr),
        .s_axi_bid(bid),.s_axi_bresp(bresp),.s_axi_bvalid(bv),.s_axi_bready(br),
        .s_axi_arid(12'h4c1),.s_axi_araddr(ar),.s_axi_arlen(4'd0),.s_axi_arsize(3'd2),
        .s_axi_arburst(2'b01),.s_axi_arlock(2'b0),.s_axi_arcache(4'd0),.s_axi_arprot(3'b0),
        .s_axi_arqos(4'd0),.s_axi_arvalid(arv),.s_axi_arready(arr),
        .s_axi_rid(rid),.s_axi_rdata(rd),.s_axi_rresp(resp),.s_axi_rlast(last),
        .s_axi_rvalid(rv),.s_axi_rready(rr),
        .m_axi_awaddr(ma),.m_axi_awprot(wap),.m_axi_awvalid(mawv),.m_axi_awready(mawr),
        .m_axi_wdata(mwd),.m_axi_wstrb(mwe),.m_axi_wvalid(mwv),.m_axi_wready(mwr),
        .m_axi_bresp(mbresp),.m_axi_bvalid(mbv),.m_axi_bready(mbr),
        .m_axi_araddr(mr),.m_axi_arprot(rap),.m_axi_arvalid(marv),.m_axi_arready(marr),
        .m_axi_rdata(mrd),.m_axi_rresp(mresp),.m_axi_rvalid(mrv),.m_axi_rready(mrr));
    wire [11:0] addr;
    wire [31:0] dout,din;
    wire [3:0] we;
    wire en,brst,bclk;
    y044_ps_regs_0 regs(
        .s_axi_aclk(clk),.s_axi_aresetn(reset_n),
        .s_axi_awaddr(ma[11:0]),.s_axi_awprot(wap),.s_axi_awvalid(mawv),.s_axi_awready(mawr),
        .s_axi_wdata(mwd),.s_axi_wstrb(mwe),.s_axi_wvalid(mwv),.s_axi_wready(mwr),
        .s_axi_bresp(mbresp),.s_axi_bvalid(mbv),.s_axi_bready(mbr),
        .s_axi_araddr(mr[11:0]),.s_axi_arprot(rap),.s_axi_arvalid(marv),.s_axi_arready(marr),
        .s_axi_rdata(mrd),.s_axi_rresp(mresp),.s_axi_rvalid(mrv),.s_axi_rready(mrr),
        .bram_rst_a(brst),.bram_clk_a(bclk),.bram_en_a(en),.bram_we_a(we),.bram_addr_a(addr),
        .bram_wrdata_a(din),.bram_rddata_a(dout));
    wire rst_n;
    reset_sync u_reset(clk,reset_n && !brst,rst_n);
    reg [6:0] div=0;
    always @(posedge clk) div<=(!rst_n || div==99) ? 0 : div+1'b1;
    wire [167:0] triggers;
    wire [3:0] coils;
    wire room_v_fv,room_i_fv;
    wire reply,healthy,plc_enable_n,reset_light,ov_light,oc_light,power_on,red,yellow,green,buzzer;
    always @(negedge clk) if(rst_n && {triggers,coils,reply,power_on}!==0)
        $fatal(1,"uncommanded action during AXI access");
    y044_control controller(
        .clk(clk),.rst_n(rst_n),.bus_en(en),.bus_we(we),.bus_addr(addr),
        .bus_wdata(din),.bus_rdata(dout),.trip_pins(6'd0),
        .ext_reset_n(1'b1),.ext_enable_n(1'b1),.ext_time_n(1'b1),
        .plc_ok_i(1'b1),.safety_ok_i(1'b1),.remote_i(1'b0),.power_fb_i(1'b0),
        .h1_i(5'd0),.h2_i(5'd0),.link_ok(1'b1),.link_fresh(1'b0),
        .loss(168'b0),.link_errors(32'd0),.link_seq(9'd0),
        .adc_ok(1'b1),.adc_fresh(div==99),.raw_v(14'd5461),
        .raw_i(14'd250),.adc_errors(32'd0),.*);
    integer reads=0,writes=0,strobesc=0,i;
    always @(posedge clk) if(rst_n && en && |we) strobesc<=strobesc+1;
    task automatic write(input [11:0] address,input [31:0] value,input [3:0] sel=15);
        integer skew;
        begin
            skew=writes%4;
            fork
                begin
                    repeat(skew+1) @(negedge clk); aw=32'h40000000+address; awv=1;
                    do @(posedge clk); while(awr!==1);
                    @(negedge clk); awv=0;
                end
                begin
                    repeat(4-skew) @(negedge clk); wd=value; be=sel; wv=1;
                    do @(posedge clk); while(wr!==1);
                    @(negedge clk); wv=0;
                end
            join
            repeat(skew+1) @(negedge clk); br=1;
            do @(posedge clk); while(bv!==1);
            if(bresp!==0 || bid!==12'h7c9) $fatal(1,"B response %h %h",bresp,bid);
            @(negedge clk); br=0; writes=writes+1;
            if(strobesc!=writes) $fatal(1,"multiple write strobes for one command");
        end
    endtask
    task automatic check(input [11:0] address,input [31:0] expected,input [31:0] mask='1);
        reg [31:0] saved;
        begin
            @(negedge clk); ar=32'h40000000+address; arv=1;
            do @(posedge clk); while(arr!==1);
            @(negedge clk); arv=0;
            do @(posedge clk); while(rv!==1);
            saved=rd;
            repeat(reads%5) @(posedge clk);
            @(negedge clk); rr=1;
            @(posedge clk);
            if(!rv || resp!==0 || rid!==12'h4c1 || last!==1 || rd!==saved ||
               (rd & mask)!==(expected & mask))
                $fatal(1,"R response %h expected %h actual %h held %h",address,expected,rd,saved);
            @(negedge clk); rr=0; reads=reads+1;
        end
    endtask
    reg [31:0] cfg[0:19];
    initial begin
        #500; reset_n=1;
        wait(rst_n); repeat(8) @(negedge clk);
        check('h000,32'h59303434);
        check('h004,32'h00010000);
        check('h178,300000000);
        check('h17c,1000000);
        write('h14,32'ha440ffff); check('h14,65535);
        write('h14,32'ha4400000); check('h14,0);
        cfg[0]=0; cfg[1]=500; cfg[2]=100; cfg[3]=10000; cfg[4]=0; cfg[5]=1;
        cfg[6]=620; cfg[7]=220; cfg[8]=5; cfg[9]=10; cfg[10]=1;
        cfg[11]=32'h20002000; cfg[12]=32768; cfg[13]=32768;
        for(i=14;i<20;i=i+1) cfg[i]=1<<(i-14);
        for(i=0;i<20;i=i+1) begin
            write('h20+i*4,cfg[i]); check('h20+i*4,cfg[i]);
        end
        check('h18,0);
        write('h10,32'h59440001); check('h10,32'h00010101); check('h160,500);
        write('h10,32'h59440002); check('h10,32'h00020002); // still cooling down
        write('h24,400,3); check('h24,500); check('h18,32'h00020000);
        check('h008,32'h418,32'h41f);
        write('h10,32'h59440020); check('h10,32'h00030120);
        check('h154,{16'd43688,16'd2000});
        check('h070,0);
        $display("PASS tb_axi actual Vivado AXI3 converter and AXI BRAM netlists, %0d writes, %0d reads, backpressure and byte strobes",writes,reads);
        $finish;
    end
    initial begin #100000; $fatal(1,"AXI timeout reads=%d writes=%d",reads,writes); end
endmodule
