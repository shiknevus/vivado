`timescale 1ns/1ps
// Installation order and allocation arithmetic. Channel 0 = PSM #1.
package psm_pkg;
    function automatic integer coarse_index(input integer k);
        case (k % 4)
            0: coarse_index = 2   + k/4;
            1: coarse_index = 42  + k/4;
            2: coarse_index = 86  + k/4;
            default: coarse_index = 126 + k/4;
        endcase
    endfunction
    function automatic integer fine_index(input integer k);
        case(k)
            0: fine_index=0;
            1: fine_index=167;
            2: fine_index=83;
            default: fine_index=84;
        endcase
    endfunction
    function automatic integer half_index(input integer k);
        case(k)
            0: half_index=1;
            1: half_index=166;
            2: half_index=82;
            default: half_index=85;
        endcase
    endfunction
    function automatic [2:0] pop4(input [3:0] v);
        pop4 = {2'b0,v[0]} + v[1] + v[2] + v[3];
    endfunction
    function automatic [4:0] pop16(input [15:0] v);
        pop16 = {2'b0,pop4(v[3:0])} + pop4(v[7:4]) + pop4(v[11:8]) + pop4(v[15:12]);
    endfunction
    function automatic [3:0] take4(input [3:0] good, input [2:0] n);
        integer i;
        reg [2:0] count;
        begin
            count=0;
            take4=0;
            for (i=0;i<4;i=i+1) begin
                if (good[i] && count<n) begin
                    take4[i]=1'b1;
                    count=count+1'b1;
                end
            end
        end
    endfunction
endpackage
