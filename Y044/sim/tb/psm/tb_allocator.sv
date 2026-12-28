`timescale 1ns/1ps
module tb_allocator;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    reg [167:0] blocked=0;
    reg [9:0] steps=0;
    reg [3:0] phase=0;
    wire [167:0] selected;
    wire impossible;
    psm_allocator dut(.*);
    integer cases=0;
    // Independent arithmetic oracle, in 100 V units. No DUT mapping helpers.
    function automatic integer weight(input integer channel);
        case(channel)
          1,84,85,168: weight=2;
          2,83,86,167: weight=5;
          default: weight=10;
        endcase
    endfunction
    reg [167:0] masks[0:6];
    integer req[0:6];
    integer i,j,n,seed=52311,k;
    integer total,f,h,c;
    reg [167:0] test_mask;
    reg possible;
    task automatic run_case(input integer m, input [167:0] mask,input integer p);
        begin
            @(negedge clk); steps=m; blocked=mask; phase=p;
            for(i=6;i>0;i=i-1) begin masks[i]=masks[i-1]; req[i]=req[i-1]; end
            masks[0]=mask; req[0]=m;
            @(posedge clk); #1;
            if(cases>=6) begin
                total=0; f=0; h=0; c=0;
                for(j=0;j<168;j=j+1) begin
                    if(selected[j]) total=total+weight(j+1);
                    if(!masks[6][j]) case(weight(j+1))
                        2: f=f+1;
                        5: h=h+1;
                        10: c=c+1;
                    endcase
                end
                possible=req[6]<=600 && (req[6]%5)<=f && (req[6]/5)<=c+(h/2);
                if ((^selected)===1'bx || impossible!==!possible || (selected&masks[6])!==0 ||
                    total!=(possible ? 2*req[6] : 0)) begin
                    $display("case %0d steps=%0d total=%0d possible=%b impossible=%b",cases,req[6],total,possible,impossible);
                    $fatal(1,"allocator mask=%h plan=%h",masks[6],selected);
                end
            end
            cases=cases+1;
        end
    endtask
    initial begin
        repeat(10) @(negedge clk);
        rst_n=1;
        for(k=0;k<10;k=k+1) for(n=0;n<=600;n=n+1) run_case(n,0,k);
        for(k=0;k<168;k=k+1) begin
            run_case(600,168'd1<<k,k%10);
            run_case(599,168'd1<<k,k%10);
            run_case(598,168'd1<<k,k%10);
        end
        for(k=0;k<3500;k=k+1) begin
            test_mask={$random(seed),$random(seed),$random(seed),$random(seed),$random(seed),$random(seed)};
            run_case(($random(seed)&32'h3ff),test_mask,k%10);
        end
        run_case(1,{168{1'b1}},2);
        run_case(0,{168{1'b1}},2);
        run_case(601,0,2);
        for(k=0;k<6;k=k+1) run_case(0,0,0);
        $display("PASS tb_allocator %0d exact-or-fail selections",cases-6);
        $finish;
    end
endmodule
