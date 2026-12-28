`timescale 1ns/1ps
// Frame check functions shared by the transmitter and receiver of each link.
package link_crc_pkg;
    // MSB first, polynomial x^16+x^12+x^5+1. Three bits per LAN2 beat.
    function automatic [15:0] crc16_3(input [15:0] r, input [2:0] d);
        integer k;
        reg [15:0] x;
        begin
            x=r;
            for (k=2;k>=0;k=k-1)
                x={x[14:0],1'b0} ^ ((x[15]^d[k]) ? 16'h1021 : 16'h0000);
            crc16_3=x;
        end
    endfunction
    function automatic [11:0] crc12_1(input [11:0] r, input d);
        crc12_1={r[10:0],1'b0} ^ ((r[11]^d) ? 12'h80f : 12'b0);
    endfunction
endpackage
