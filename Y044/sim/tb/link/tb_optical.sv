`timescale 1ns/1ps
module tb_optical;
    reg clk=0, fast_clk=0, source_clk=0, rst_n=0;
    always #5 clk=~clk;
    always #2.5 fast_clk=~fast_clk;
    // Sweep receive phase across a full chip over time.
    initial begin #0.81; forever #2.501 source_clk=~source_clk; end
    wire serial,cs_n,sclk,ch,pden;
    reg miso=0,flip=0,unplug=0;
    wire [13:0] v,i;
    wire fresh,ok;
    wire [31:0] errors;
    y044_a3 tx(source_clk,rst_n,miso,cs_n,sclk,ch,pden,serial);
    optical_rx rx(fast_clk,rst_n,unplug ? 1'b0 : serial^flip,clk,rst_n,v,i,fresh,ok,errors);
    integer count=0, edges=0, hits=0;
    integer pos;
    reg [7:0] marker=0;
    reg [43:0] contents=0;
    reg checked=0;
    // Independent first-frame check, using a fixed externally calculated
    // CRC, at the A3 pin before the A4 decoder or any injected error.
    initial begin
        wait(rst_n); @(posedge serial);
        for(pos=4;pos<100;pos=pos+1) begin
            @(negedge source_clk);
            if(pos<12) marker={marker[6:0],serial};
            else if(!pos[0]) contents={contents[42:0],serial};
            else if(contents[0]===serial) $fatal(1,"Manchester violation");
            @(negedge source_clk);
        end
        if(marker!==8'hf3 || contents!==44'h0b8003109a8)
            $fatal(1,"independent sample vector %h %h",marker,contents);
        checked=1;
    end
    reg [13:0] last_result=0,source_value=0;
    realtime last_cs,last_edge,last_fresh,last_rise,last_release;
    // Independent behavioural ADC, conversion returns one frame later.
    always @(negedge cs_n) if(rst_n) begin
        if(ch!==(count%2==1) || pden!==0) $fatal(1,"CH SEL order/powerdown");
        if(count>0 && ($realtime-last_cs<499.8 || $realtime-last_cs>500.3 ||
                       $realtime-last_edge<80 || $realtime-last_release<25)) $fatal(1,"ADC frame or acquisition");
        last_cs=$realtime;
        source_value=(ch ? 14'h2e00 : 14'h0310) + ((count/2)%256);
        edges=0;
        miso<=#13.5 last_result[13];
        count=count+1;
    end
    always @(posedge sclk) if(!cs_n) begin
        if(edges==0 && $realtime-last_cs<3.5) $fatal(1,"CS setup");
        if(edges!=0 && $realtime-last_edge<8) $fatal(1,"SCLK low width");
        if(edges==1 && ch!==(count%2==1)) $fatal(1,"CH SEL missed second rising edge");
        last_rise=$realtime;
    end
    always @(ch) if(rst_n && count>0 && (cs_n || $realtime-last_cs<15 || $realtime-last_cs>40))
        $fatal(1,"CH SEL outside conversion window");
    always @(negedge sclk) if(!cs_n) begin
        if($realtime-last_rise<8) $fatal(1,"SCLK high width");
        if(edges==0 && $realtime-last_cs<25) $fatal(1,"early first capture");
        if(edges>0 && $realtime-last_edge<25) $fatal(1,"capture enable too early");
        last_edge=$realtime;
        edges=edges+1;
        if(edges<14) miso<=#10 last_result[13-edges];
        else miso<=#10 1'b0;
    end
    always @(posedge cs_n) if(rst_n && count>0) begin
        if(edges!=16 || $realtime-last_edge<10) $fatal(1,"bad ADC clock count/hold");
        last_release=$realtime;
        last_result=source_value;
    end
    always @(posedge fresh) begin
        #1;
        if(i<14'h0310 || i>14'h040f || v-i!=14'h2af0) $fatal(1,"torn or swapped pair %h %h",v,i);
        if(hits>0 && hits<200 && ($realtime-last_fresh<980 || $realtime-last_fresh>1020))
            $fatal(1,"failed 1 MHz pairing");
        hits=hits+1;
        last_fresh=$realtime;
    end
    initial begin
        #800000; $fatal(1,"optical timeout hits %0d errors %0d",hits,errors);
    end
    initial begin
        #53; rst_n=1;
        wait(hits>=200);
        if(!checked || errors!=0) $fatal(1,"phase drift false trip");
        wait(tx.u_tx.t==81); #1; flip=1; #10; flip=0;
        wait(!ok); wait(ok);
        if(!errors) $fatal(1,"no corruption fault");
        unplug=1; #3600;
        if(ok) $fatal(1,"fiber loss not detected");
        unplug=0; wait(ok); repeat(5) @(posedge fresh);
        $display("PASS tb_optical %0d ADC frames, %0d decoded pairs, drift, corruption, unplug",count,hits);
        $finish;
    end
endmodule
