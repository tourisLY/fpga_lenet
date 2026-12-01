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

    parameter ICW = $clog2(IC),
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

    localparam IDLE = 3'b000, BIAS = 3'b001, READ = 2'b010,
                MAC = 3'b011, DONE = 3'b100; 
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
                next_state = READ;
            end
            READ: begin
                if(mac_done) next_state = DONE;
                else next_state = MAC;
            end
            MAC: begin
                if(mac_done) next_state = DONE;
                else next_state = MAC;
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
        end else begin
            case(state)
                IDLE: begin
                    busy <= 0;
                    done <= 0;
                end
                BIAS: begin
                    busy <= 1;
                    done <= 0;
                end
                READ: begin
                    busy <= 1;
                    done <= 0;
                end
                MAC: begin
                    busy <= 1;
                    done <= 0;
                end
                DONE: begin
                    busy <= 0;
                    done <= 1;
                end
            endcase
        end
    end
endmodule