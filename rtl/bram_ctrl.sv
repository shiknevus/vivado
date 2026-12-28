module bram_ctrl #(
    parameter integer READ_NUM = 200
)(
    input                               clk_100m,
    input                               rst_n,

    output              [31:0]          BRAM_PORTB_0_addr,
    output              [31:0]          BRAM_PORTB_0_din,
    input               [31:0]          BRAM_PORTB_0_dout,
    output                              BRAM_PORTB_0_en,
    output                              BRAM_PORTB_0_rst,
    output              [3:0]           BRAM_PORTB_0_we,

    output reg          [31:0]          bram_data [0:READ_NUM-1]
);

reg        state;
reg [31:0] addr_index;
reg [31:0] bram_addr;
reg [31:0] bram_din;
reg [3:0]  bram_we;

assign BRAM_PORTB_0_addr = bram_addr;
assign BRAM_PORTB_0_din  = bram_din;
assign BRAM_PORTB_0_en   = rst_n;
assign BRAM_PORTB_0_rst  = ~rst_n;
assign BRAM_PORTB_0_we   = bram_we;

integer i;

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        state      <= 1'b0;
        addr_index <= 32'd0;
        bram_addr  <= READ_NUM << 2;
        bram_din   <= 32'd0;
        bram_we    <= 4'b0000;
    end else begin
        case (state)
            // 判断flag
            1'b0: begin
                bram_addr  <= READ_NUM << 2;
                bram_din   <= 32'd0;
                bram_we    <= 4'b0000;
                addr_index <= 32'd0;

                if (BRAM_PORTB_0_dout == 32'h000000AA) begin
                    state <= 1'b1;
                end
            end

            // 读数据，读完后写flag=0
            1'b1: begin
                if (addr_index < READ_NUM) begin
                    bram_addr  <= addr_index << 2;
                    bram_we    <= 4'b0000;
                    addr_index <= addr_index + 32'd1;
                end else begin
                    bram_addr  <= READ_NUM << 2;
                    bram_din   <= 32'h00000000;
                    bram_we    <= 4'b1111;
                    addr_index <= 32'd0;
                    state      <= 1'b0;
                end
            end
			default: begin
			    state      <= 1'b0;
			    addr_index <= 32'd0;
			    bram_addr  <= READ_NUM << 2;
			    bram_din   <= 32'd0;
			    bram_we    <= 4'b0000;
			end
        endcase
    end
end

always @(posedge clk_100m or negedge rst_n) begin
    if (!rst_n) begin
        for (i = 0; i < READ_NUM; i = i + 1) begin
            bram_data[i] <= 32'd0;
        end
    end else begin
        if (state == 1'b1 && addr_index != 32'd0) begin
            bram_data[addr_index - 32'd1] <= BRAM_PORTB_0_dout;
        end
    end
end

endmodule