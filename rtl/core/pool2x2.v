// 2x2池化层

`include "nn_pkg.vh"

module pool2x2
#(
    parameter IW= 16,        //注意，这里的数字只是示例，实际由例化时填充。
    parameter IH = 11,
    parameter C = 11,
    parameter OW = IW/2,
    parameter OH = IH/2,
    // parameter OC = C,
    parameter ADDR_IN_W = $clog2(IW * IH * C),
    parameter ADDR_OUT_W = $clog2(OW * OH * C),
)
(
    input wire clk,
    input wire rst_n,

    input wire start,
    output reg busy,
    output reg done,

    output reg i_rd_en,
    output reg [ADDR_IN_W-1:0] i_rd_addr,
    input wire signed [`ACT_W-1:0] i_data,

    output reg o_wr_en,
    output reg [ADDR_OUT_W-1:0] o_wr_addr,
    output reg signed [`ACT_W-1:0] o_data
);

    localparam IDLE = 2'b00, 
               RUN = 2'b01, 
               WRITE = 2'b10,
               DONE = 2'b11;
    localparam state,next_state;

    reg [1:0] pool_index;

    reg [$clog2(IW):0] w;
    reg [$clog2(IH):0] h;
    reg [$clog2(C):0] c;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;
        case(state)
            IDLE: begin
                if(start) begin
                    next_state = RUN;
                end
            end
            RUN: begin
                if(i_rd_addr == IW*IH*C-1) begin
                    next_state = WRITE;
                end
            end
            WRITE: begin
                if(o_wr_addr == OW*OH*C-1) begin
                    next_state = DONE;
                end
            end
            DONE: begin
                next_state = IDLE;
            end
        endcase
    end

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            busy <= 0;
            done <= 0;
            i_rd_en <= 0;
            i_rd_addr <= 0;
            o_wr_en <= 0;
            o_wr_addr <= 0;
            o_wr_data <= 0;

            pool_index <= 0;
            w <= 0;
            h <= 0;
            c <= 0;
        end
        else begin
            case(state)
                IDLE:begin
                    if(start)begin
                        busy <= 1;
                        done <= 0;
                        i_rd_en <= 1;
                        i_rd_addr <= 0;
                        o_wr_en <= 0;
                        o_wr_addr <= 0;
                        o_wr_data <= 0;

                        pool_index <= 0;
                        w <= 0;
                        h <= 0;
                        c <= 0;
                    end
                end
                RUN:begin
                    
                    case(pool_index)
                        0:begin
                            
                        end
                        1:begin
                        end
                        2:begin
                        end
                        3:begin
                        end
                    endcase
                end
                WRITE:begin
                end
                DONE:begin
                end
            endcase
        end
    end
endmodule