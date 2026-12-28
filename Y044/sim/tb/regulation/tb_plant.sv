`timescale 1ns/1ps
// A deliberately SIMPLE digital plant for feedback verification. This is
// neither an electrical model nor a prediction of HV hardware performance.
// Each us, the virtual measurement moves halfway to the applied command,
// including a specified static gain error. A bipolar ADC quantizes the result.
module tb_plant;
    reg clk=0, rst_n=0, running=0;
    always #5 clk=~clk;
    reg [6:0] div=0;
    always @(posedge clk) div<=div==99 ? 0 : div+1'b1;
    wire adc_fresh=div==99;
    reg [13:0] raw_v=0;
    reg [3:0] trim_steps=0;
    wire [15:0] v_q,i_q,peak_v,peak_i;
    wire [9:0] regulated,demand;
    wire plateau,ov,oc,uv,sample,impossible;
    wire [167:0] plan;
    vi_monitor loop_filter(clk,rst_n,10'd500,10'd600,9'd220,4'd5,6'd10,trim_steps,
        14'd8192,14'd8192,18'd32768,18'd32768,raw_v,14'd1638,adc_fresh,
        running,plateau,1'b0,v_q,i_q,regulated,ov,oc,uv,peak_v,peak_i,sample);
    linear_ramp edge_gen(clk,rst_n,running,10'd500,10'd200,regulated,demand,plateau);
    psm_allocator alloc(clk,rst_n,demand,168'b0,4'd0,plan,impossible);
    integer fd,n,us,command_v,feedback_v,eq_v,adc,low,high;
    function automatic integer volts(input [167:0] mask);
        integer index;
        begin
            volts=0;
            for(index=1;index<=168;index=index+1) if(mask[index-1]) case(index)
                1,84,85,168: volts=volts+200;
                2,83,86,167: volts=volts+500;
                default: volts=volts+1000;
            endcase
        end
    endfunction
    task automatic profile(input integer run_id,input integer permille,input integer limit);
        begin
            running=0; trim_steps=limit; feedback_v=0; raw_v=0;
            repeat(4) @(posedge sample);
            @(negedge clk); running=1; low=150000; high=0;
            for(us=1;us<=1000;us=us+1) begin
                @(negedge clk); while(!adc_fresh) @(negedge clk);
                command_v=volts(plan);
                if(impossible || ov || oc || uv || command_v>100000+200*limit)
                    $fatal(1,"illegal plant command during case %d",run_id);
                eq_v=command_v*permille/1000;
                feedback_v=(feedback_v+eq_v+1)/2;
                adc=(feedback_v*8192+75000)/150000;
                raw_v=adc;
                if(us>=800) begin
                    if(feedback_v<low) low=feedback_v;
                    if(feedback_v>high) high=feedback_v;
                end
                $fdisplay(fd,"%0d,%0d,%0d,%0d,%0d,%0d,%0d",run_id,us,permille,limit,command_v,feedback_v,adc);
            end
            if(run_id==0 && (low!=98800 || high!=98800)) $fatal(1,"open-loop baseline");
            if((run_id==1 || run_id==2) && (low<99800 || high>100200)) $fatal(1,"trim did not settle");
            if(run_id==3 && (regulated!=503 || low>=99000)) $fatal(1,"trim should saturate");
            $display("plant case=%0d gain=%0d/1000 limit=%0d last201us_V=[%0d,%0d]",run_id,permille,limit,low,high);
        end
    endtask
    initial begin
        fd=$fopen("plant.csv","w"); if(!fd) $fatal(1,"plant output");
        $fdisplay(fd,"case_id,time_us,gain_permille,limit_steps,command_V,model_V,adc_code");
        repeat(6) @(negedge clk); rst_n=1;
        profile(0,988,0); profile(1,988,10); profile(2,1012,10); profile(3,980,3);
        $fclose(fd);
        $display("PASS tb_plant simplified 100kV discrete model, +/-1.2 percent gain error and bounded trim, 4000 samples");
        $finish;
    end
    initial begin #5000000; $fatal(1,"timeout"); end
endmodule
