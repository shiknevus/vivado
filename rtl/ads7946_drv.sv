module ads7946_drv (
    input wire              clk_160m,
    input wire              rst_n,
    input wire              enable,
    
    output reg              ch_sel,
    output reg              cs_n,
    output reg              sclk,
    input wire              sdo,

    output reg              data_valid,
    output reg [13:0]       adc_data,
    output reg              adc_channel
);

localparam IDLE      = 3'd0;
localparam WAIT_CS_L = 3'd1;
localparam CS_LOW    = 3'd2;
localparam WAIT_CS_H = 3'd3;
localparam CS_HIGH   = 3'd4;

parameter 	D_BEGIN = 0,
			D_HALF = 1,
			D_HHALF = 2,
			D_END = 3;

reg [5:0] sclk_cnt;
reg [5:0] bit_cnt;
reg [2:0] state;
reg [15:0] shift_reg;
reg sample_done;
reg cs_n_en;
reg next_channel;
reg ch_sel_updated;

always @(posedge clk_160m or negedge rst_n) begin
    if (!rst_n) begin
        sclk_cnt <= D_BEGIN;
        sclk <= 1'b0;
    end else if (!enable) begin
        sclk_cnt <= D_BEGIN;
        sclk <= 1'b0;
    end else begin
        sclk_cnt <= sclk_cnt + 1'b1;
        if (sclk_cnt == D_END) begin
            sclk <= 1'b1;
        end else if (sclk_cnt == D_HALF) begin
            sclk <= 1'b0;
        end
        if (sclk_cnt == D_END) begin
            sclk_cnt <= D_BEGIN;
        end
    end
end

always @(posedge clk_160m or negedge rst_n) begin
    if (!rst_n) begin
        cs_n <= 1'b1;
        ch_sel <= 1'b0;
        bit_cnt <= 0;
        state <= IDLE;
        shift_reg <= 16'd0;
        data_valid <= 1'b0;
        adc_data <= 14'd0;
        adc_channel <= 1'b0;
        sample_done <= 1'b0;
        next_channel <= 1'b1;
        ch_sel_updated <= 1'b0;
    end else if (!enable) begin
        cs_n <= 1'b1;
        state <= IDLE;
        bit_cnt <= 0;
        data_valid <= 1'b0;
        sample_done <= 1'b0;
        ch_sel_updated <= 1'b0;
    end else begin
        data_valid <= 1'b0;
        
        case (state)
            IDLE: begin
                cs_n <= 1'b1;
                bit_cnt <= 0;
                if (sclk_cnt == D_END) begin
                    state <= WAIT_CS_L;
                end
            end
            
            WAIT_CS_L: begin
                if (sclk_cnt == D_HHALF) begin
                    cs_n <= 1'b0;
                    ch_sel_updated <= 1'b0;
                    state <= CS_LOW;
                end
            end
            
            CS_LOW: begin
                cs_n <= 1'b0;
                if (sclk_cnt == D_HALF) begin
                    shift_reg <= {shift_reg[15:0], sdo};
                    if (bit_cnt <= 6'd15) begin
                        bit_cnt <= bit_cnt + 1'b1;
                    end
                    
                    if (bit_cnt == 6'd15) begin
                        sample_done <= 1'b1;
                    end
                end
                
                if (!ch_sel_updated && sclk_cnt == D_BEGIN) begin
                    ch_sel <= next_channel;
                    ch_sel_updated <= 1'b1;
                end
                
                if (sample_done && (sclk_cnt == D_HHALF)) begin
                    cs_n <= 1'b1;
                    state <= WAIT_CS_H;
                    
                    adc_data <= shift_reg[15:2];
                    adc_channel <= next_channel ? 1'b1 : 1'b0;
                    data_valid <= 1'b1;
                    
                    next_channel <= ~next_channel;
                    sample_done <= 1'b0;
                    bit_cnt <= 0;
                end
            end
            
            WAIT_CS_H: begin
                cs_n <= 1'b1;
                if (sclk_cnt == D_HHALF) begin
                    state <= CS_HIGH;
                end
            end
            
            CS_HIGH: begin
                cs_n <= 1'b1;
                if (sclk_cnt == D_END) begin
					if (bit_cnt <= 1) begin
						bit_cnt <= bit_cnt + 1;
					end
					else begin
						bit_cnt <= 0;
						state <= WAIT_CS_L;
					end
                end
            end
            
            default: begin
                state <= IDLE;
            end
        endcase
    end
end

endmodule