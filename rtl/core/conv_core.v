//  单点卷积

`include "nn_pkg.vh"

module conv_core
#(
    parameter IC = 1,
    parameter OC = 6,
    parameter IH = 32,
    parameter IW = 32,
    parameter K = 5,

    parameter OH = IH - K + 1,
    parameter OW = IW - K + 1,

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter ICW = (IC <= 1) ? 1 : $clog2(IC),
    parameter KW = $clog2(K),
    parameter OCW = $clog2(OC),
    parameter OHW = $clog2(OH),
    parameter OWW = $clog2(OW),

    parameter IAW = $clog2(IC * IH * IW),
    parameter WAW = $clog2(IC * OC * K * K),
    parameter BAW = OCW,

    parameter SHIFT = 8,
    parameter RELU = 1
)
(
    input wire clk,
    input wire rst_n,

    input wire start,
    input wire [OCW-1:0] oc,
    input wire [OHW-1:0] oh,
    input wire [OWW-1:0] ow,

    output reg busy,
    output reg done,

    output reg i_rd_en,
    output reg [IAW-1:0] i_rd_addr,
    input wire signed [ACT_W-1:0] i_data,

    output reg w_rd_en,
    output reg [WAW-1:0] w_rd_addr,
    input wire signed [WGT_W-1:0] w_data,

    output reg b_rd_en,
    output reg [BAW-1:0] b_rd_addr,
    input wire signed [ACC_W-1:0] b_data,

    output reg signed [ACT_W-1:0] o_q
);

    
    reg [ICW-1:0] ic;
    reg [KW-1:0] kh;
    reg [KW-1:0] kw;


    reg [OCW-1:0] oc_r;
    reg [OHW-1:0] oh_r;
    reg [OWW-1:0] ow_r;
    reg [1:0] bias_state;
    reg [1:0] read_state;
    // localparam MAC_CYCLES = IC * K * K;

    reg signed [ACC_W-1:0] acc_data;
    reg relu_start;
    wire relu_done;
    wire signed [ACT_W-1:0] relu_out;

    requant #(
        .IN_W(ACC_W),
        .OUT_W(ACT_W),
        .SHIFT(SHIFT),
        .RELU(RELU)
    )
    u_requant
    (
        .clk(clk),
        .rst_n(rst_n),

        .i_valid(relu_start),
        .in_data(acc_data),

        .o_valid(relu_done),
        .out_data(relu_out)
    );



    localparam IDLE = 3'b000, BIAS = 3'b001, READ = 3'b010,
                MAC = 3'b011, DONE = 3'b100, WAIT = 3'b101; 
    reg [2:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    always @(*) begin
        case(state)
            IDLE: begin
                if(start) next_state = BIAS;
                else next_state = IDLE;
            end
            BIAS: begin
                if(bias_state == 2)next_state = READ;
                else next_state = BIAS;
            end
            READ: begin
                if(read_state == 1)next_state = MAC;
                else next_state =READ;
            end
            MAC: begin
                if(ic == IC-1 && kh == K-1 && kw == K-1) next_state = WAIT;
                else next_state = READ;
            end
            WAIT: begin
                if(relu_done) next_state = DONE;
                else next_state = WAIT;
            end
            DONE: begin
                next_state = IDLE;
            end
            default: next_state = IDLE;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            busy <= 0;
            done <= 0;

            i_rd_en <= 0;
            i_rd_addr <= 0;
            w_rd_en <= 0;
            w_rd_addr <= 0;
            b_rd_en <= 0;
            b_rd_addr <= 0;

            ic <= 0;
            kh <= 0;
            kw <= 0;
            oc_r <= 0;
            oh_r <= 0;
            ow_r <= 0;
            bias_state <= 0;
            read_state <= 0;
            acc_data <= 0;

            relu_start <= 0;
        end else begin
            case(state)
                IDLE: begin
                    busy <= 0;
                    done <= 0;
                    if(start)begin
                        busy <= 1;
                        done <= 0;

                        oc_r <= oc;
                        oh_r <= oh;
                        ow_r <= ow;

                        ic <= 0;
                        kh <= 0;
                        kw <= 0;

                        bias_state <= 0;
                        read_state <= 0;
                        acc_data <= 0;
                        relu_start <= 0;
                    end
                end
                BIAS: begin
                    case(bias_state)
                        0:begin
                            b_rd_en <= 1;
                            b_rd_addr <= oc_r;
                            bias_state <= 1;
                        end
                        1:begin
                            b_rd_en <= 0;
                            bias_state <= 2;
                        end
                        2:begin
                            acc_data <= b_data;
                            bias_state <= 0;
                        end
                    endcase
                end
                READ: begin
                    case(read_state)
                        0:begin
                            i_rd_en <= 1;
                            i_rd_addr <= (ic * IH + (oh_r + kh)) * IW + (ow_r + kw);

                            w_rd_en <= 1;
                            w_rd_addr <= ((oc_r * IC + ic) * K + kh) * K + kw; 
                            read_state <= 1;
                        end
                        1:begin
                            i_rd_en <= 0;
                            i_rd_addr <= 0;
                            w_rd_en <= 0;
                            w_rd_addr <= 0;
                            read_state <= 0;
                        end
                    endcase
                end
                MAC: begin
                    acc_data <= acc_data + i_data * w_data;

                    if(kw == K-1)begin
                        kw <= 0;
                        if(kh == K-1)begin
                            kh <= 0;
                            if(ic == IC-1)begin
                                ic <= 0;
                                relu_start <= 1;
                            end
                            else begin
                                ic <= ic + 1;
                            end
                        end
                        else begin
                            kh <= kh + 1;
                        end
                    end
                    else begin
                        kw <= kw + 1;
                    end
                end
                WAIT:begin
                    relu_start <= 0;
                    i_rd_en <= 0;
                    w_rd_en <= 0;
                end
                DONE: begin
                    o_q <= relu_out;
                    busy <= 0;
                    done <= 1;
                end
            endcase
        end
    end
endmodule