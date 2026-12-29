`timescale 1ns/1ps
module tb_link;
    reg clk=0,txclk=0,rst_n=0,flip=0,stop_clk=0;
    always #5 clk=~clk;
    always #5.001 txclk=~txclk;
    reg [45:0] b0=0,b1=0,b2=0,b3=0;
    wire fclk;
    wire [2:0] data;
    wire [167:0] loss;
    wire ok,fresh;
    wire [31:0] errors;
    wire [8:0] seq_no;
    y044_a5 tx(txclk,rst_n,b0,b1,b2,b3,fclk,data);
    a4_link rx(clk,rst_n,fclk && !stop_clk,data^{2'd0,flip},loss,ok,fresh,errors,seq_no);
    integer i;
    reg [167:0] expected;
    time changed,slowest;
    // Fixed known-answer vector from independent polynomial division.
    // Check the physical lane order, header, payload, CRC and padding.
    reg [23:0] marker=0;
    reg [194:0] contents=0;
    reg checked=0;
    initial begin
        wait(rst_n);
        while(marker!=24'hd5a6c3) begin
            @(posedge fclk); marker={marker[20:0],data};
        end
        repeat(65) begin @(posedge fclk); contents={contents[191:0],data}; end
        if(contents!=={9'd0,168'b0,16'h2f49,2'b01}) $fatal(1,"independent LAN2 vector %h",contents);
        checked=1;
    end
    // The A5 output hold constraint relies on no data change on a forwarded
    // rising edge. Check this invariant independently of frame parsing.
    always @(data) if(rst_n && fclk===1'b1) begin
        #0; if(fclk===1'b1) $fatal(1,"LAN2 changed on the capture edge");
    end
    initial begin
        #3000000; $fatal(1,"LAN2 simulation timeout");
    end
    initial begin
        #203; rst_n=1; slowest=0;
        wait(ok); #1;
        if(!checked || loss!==0) $fatal(1,"first synchronized frame");
        for(i=0;i<168;i=i+1) begin
            expected=168'b1<<i;
            changed=$time;
            {b3,b2,b1,b0}={4'hf,expected[167:126],4'hf,expected[125:84],4'hf,expected[83:42],4'hf,expected[41:0]};
            wait(loss===expected);
            if($time-changed>slowest) slowest=$time-changed;
            if(!ok || $time-changed>3400) $fatal(1,"missing or stale module %d",i+1);
            #(i%25+1);
        end
        // Corrupt just one payload beat.
        wait(tx.u_feedback.slot==35); @(negedge fclk); #1 flip=1; @(posedge fclk); #1 flip=0;
        wait(!ok); #1;
        if(!errors) $fatal(1,"CRC corruption missed");
        wait(ok); @(negedge fclk); stop_clk=1;
        #5300;
        if(ok || errors<2) $fatal(1,"stationary clock did not trip");
        stop_clk=0; wait(ok);
        repeat(520) @(posedge fresh);
        if(!ok || loss!==expected) $fatal(1,"sequence wrap failed");
        $display("PASS tb_link 168 channels, max observed age %0d ns, CRC/timeout/wrap",slowest);
        $finish;
    end
endmodule
