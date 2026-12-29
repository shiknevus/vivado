`timescale 1ns/1ps
// A pipelined priority encoder. One new 168-bit selection per clock, no
// 168-cycle search. Sixteen cells per rotation group, four boards interleaved.
// 500 V cells are selected in pairs. A missing 200 V residue cannot be
// rounded up. An unrepresentable setpoint cancels the entire vector.
module psm_allocator (
    input wire clk, input wire rst_n,
    input wire [9:0] steps,               // 1 step = 200 V
    input wire [167:0] blocked,           // offline or quarantined
    input wire [3:0] phase,               // 0..9, changes between shots only
    output reg [167:0] selected,
    output reg impossible
);
    import psm_pkg::*;
    wire [159:0] good;
    wire [3:0] fine, half;
    genvar i,g;
    generate
        for (i=0;i<160;i=i+1) begin : physical
            assign good[i]=~blocked[coarse_index(i)];
        end
        for (i=0;i<4;i=i+1) begin : special
            assign fine[i]=~blocked[fine_index(i)];
            assign half[i]=~blocked[half_index(i)];
        end
    endgenerate

    wire [3:0] rot = phase<10 ? phase : 4'd0;
    wire [319:0] circular = {good,good} >> {rot,4'b0};
    reg [159:0] avail [0:4];
    reg [3:0] offset [0:5];
    reg [3:0] fg [0:3], hg [0:3];
    reg [7:0] kilo [0:3];
    reg [2:0] rem200 [0:3];
    reg [5:0] enable_pipe;
    reg [5:0] invalid_pipe;
    wire [17:0] product = steps * 8'd205;
    // floor(steps / 5) for all 10 bit inputs.
    wire [7:0] whole = product[17:10];
    integer k;
    always @(posedge clk) begin
        if (!rst_n) begin
            enable_pipe<=0;
            invalid_pipe<=0;
        end else begin
            enable_pipe<={enable_pipe[4:0],steps!=0};
            invalid_pipe<={invalid_pipe[4:0],steps>600};
        end
        avail[0]<=circular[159:0];
        offset[0]<=rot;
        fg[0]<=fine;
        hg[0]<=half;
        kilo[0]<=whole;
        rem200[0]<=steps-((whole<<2)+whole);
        for(k=1;k<4;k=k+1) begin
            fg[k]<=fg[k-1]; hg[k]<=hg[k-1];
            kilo[k]<=kilo[k-1]; rem200[k]<=rem200[k-1];
        end
        for(k=1;k<5;k=k+1) avail[k]<=avail[k-1];
        for(k=1;k<6;k=k+1) offset[k]<=offset[k-1];
    end

    // Rank within one block and the start rank of each block are independent.
    reg [4:0] count [0:9];
    wire [4:0] local_rank [0:159];
    reg [4:0] rank_d [0:159];
    reg [7:0] prior [0:10];
    reg [7:0] rank [0:159], rank_q [0:159];
    reg [7:0] capacity;
    generate
        for(g=0;g<10;g=g+1) begin : group_count
            always @(posedge clk) count[g]<=pop16(avail[0][16*g+:16]);
        end
        for(g=0;g<=10;g=g+1) begin : group_base
            if(g==0) begin : first
                always @(posedge clk) prior[g]<=0;
            end else begin : rest
                integer j;
                reg [7:0] sum;
                always @* begin
                    sum=0;
                    for(j=0;j<g;j=j+1) sum=sum+count[j];
                end
                always @(posedge clk) prior[g]<=sum;
            end
        end
        for(i=0;i<160;i=i+1) begin : cell_rank
            localparam [15:0] MASK=16'hffff >> (15-(i%16));
            if(i%16==15) begin : full
                assign local_rank[i]=count[i/16];
            end else begin : partial
                reg [4:0] pop;
                always @(posedge clk) pop<=pop16(avail[0][(i/16)*16+:16] & MASK);
                assign local_rank[i]=pop;
            end
            always @(posedge clk) begin
                rank_d[i]<=local_rank[i];
                rank[i]<=prior[i/16]+rank_d[i];
                rank_q[i]<=rank[i];
            end
        end
    endgenerate
    always @(posedge clk) capacity<=prior[10];

    wire [2:0] nh = pop4(hg[3]);
    wire use_pair = (kilo[3]!=0 && nh>=2);
    wire two_pairs = (nh==4 && kilo[3]>capacity+8'd1);
    wire [2:0] halves = two_pairs ? 3'd4 : use_pair ? 3'd2 : 0;
    wire [7:0] need = kilo[3] - (halves>>1);
    reg [7:0] quota;
    reg [3:0] hf4, ff4, hf5, ff5;
    reg fail4, fail5;
    always @(posedge clk) begin
        quota<=need;
        hf4<=take4(hg[3],halves);
        ff4<=take4(fg[3],rem200[3]);
        fail4<=need>capacity || pop4(fg[3])<rem200[3];
        hf5<=hf4;
        ff5<=ff4;
        fail5<=fail4;
    end
    reg [159:0] chosen;
    wire [319:0] unrotate = {chosen,chosen} << {offset[5],4'b0};
    wire [167:0] plan;
    generate
        for(i=0;i<160;i=i+1) begin : take
            always @(posedge clk) chosen[i]<=avail[4][i] && rank_q[i]<=quota;
            assign plan[coarse_index(i)] = unrotate[160+i];
        end
        for(i=0;i<4;i=i+1) begin : take_small
            assign plan[fine_index(i)]=ff5[i];
            assign plan[half_index(i)]=hf5[i];
        end
    endgenerate
    always @(posedge clk) begin
        impossible<=rst_n && enable_pipe[5] && (fail5 || invalid_pipe[5]);
        if (!rst_n || !enable_pipe[5] || fail5 || invalid_pipe[5]) selected<=0;
        else selected<=plan;
    end
endmodule
