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
    parameter ADDR_OUT_W = $clog2(OW * OH * C)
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
               DONE = 2'b10;
    reg [1:0] state,next_state;

    reg [2:0] pool_index;

    reg [$clog2(IW):0] w;
    reg [$clog2(IH):0] h;
    reg [$clog2(C):0] c;

    reg signed [`ACT_W-1:0] max_val;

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
                if(w==OW-1 && h==OH-1 && c==C-1 && pool_index==5) begin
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
            o_data <= 0; 

            pool_index <= 0;
            w <= 0;
            h <= 0;
            c <= 0;
        end
        else begin
            case(state)
                IDLE:begin
                    done <= 0;
                    if(start)begin
                        busy <= 1;
                        done <= 0;
                        // i_rd_en <= 1;
                        i_rd_addr <= 0;
                        o_wr_en <= 0;
                        o_wr_addr <= 0;
                        o_data <= 0;

                        pool_index <= 0;
                        w <= 0;
                        h <= 0;
                        c <= 0;
                        max_val <= 0;
                    end
                end
                RUN:begin                    
                    case(pool_index)
                        0:begin
                            o_wr_en <= 0;
                            i_rd_en <= 1;
                            i_rd_addr <= c*IW*IH + 2*h*IW + 2*w;
                            pool_index <= 1;
                        end
                        1:begin
                            o_wr_en <= 0;
                            i_rd_en <= 1;
                            i_rd_addr <= c*IW*IH + 2*h*IW + 2*w+1;
                            pool_index <= 2;
                        end
                        2:begin
                            o_wr_en <= 0;
                            i_rd_en <= 1;
                            i_rd_addr <= c*IW*IH + (2*h+1)*IW + 2*w;
                            pool_index <= 3;
                            max_val <= i_data;
                        end
                        3:begin
                            o_wr_en <= 0;
                            i_rd_en <= 1;
                            i_rd_addr <= c*IW*IH + (2*h+1)*IW + 2*w + 1;
                            pool_index <= 4;
                            max_val <= (i_data > max_val) ? i_data : max_val;
                        end
                        4:begin
                            o_wr_en <= 0;
                            i_rd_en <= 0;
                            pool_index <= 5;
                            max_val <= (i_data > max_val) ? i_data : max_val;
                        end
                        5:begin
                            i_rd_en <= 0;
                            o_wr_en <= 1;
                            o_wr_addr <= c*OW*OH + h*OW + w;
                            o_data <= max_val> i_data ? max_val : i_data;
                            pool_index <= 0;
                            if(w == OW-1)begin
                                w <= 0;
                                if(h == OH-1)begin
                                    h <= 0;
                                    if(c == C-1)begin
                                        c <= 0;
                                    end
                                    else begin
                                        c <= c + 1;
                                    end
                                end
                                else begin
                                    h <= h + 1;
                                end
                            end
                            else begin
                                w <= w + 1;
                            end

                        end
                    endcase
                end
                DONE:begin
                    o_wr_en <= 0;
                    busy <= 0;
                    done <= 1;
                end
            endcase
        end
    end
endmodule