//  单神经元

`include "nn_pkg.vh"

module fc_neuron
#(
    parameter IN_N = 400,

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter XAW = $clog2(IN_N),
    parameter WAW = 16,
    parameter BAW = 7,
    parameter IDX_W = 7,

    parameter SHIFT = 8,
    parameter RELU = 1
)
(
    input wire clk,
    input wire rst_n,

    input wire start,
    input wire [IDX_W-1:0] idx,
    output reg busy,
    output reg done,

    output reg x_en,
    output reg [XAW-1:0] x_addr,
    input wire signed [ACT_W-1:0] x_data,

    output reg w_en,
    output reg [WAW-1:0] w_addr,
    input wire signed [WGT_W-1:0] w_data,

    output reg b_en,
    output reg [BAW-1:0] b_addr,
    input wire signed [ACC_W-1:0] b_data,

    output reg signed [ACT_W-1:0] o_q
);

    requant #(
        .IN_W(ACC_W),
        .OUT_W(ACT_W),
        .SHIFT(SHIFT),
        .RELU(RELU)
    ) u_requant (
        .clk(clk),
        .rst_n(rst_n),

        .i_valid(done),
        .in_data(acc),

        .o_valid(),
        .out_data(o_q)
    );

    reg [$clog2(IN_N):0] idx_reg;
    reg [%clog2(IN_N):0] i;
    reg signed [ACC_W-1:0] acc;

    localparam IDLE = 2'b0, READ = 2'b1, MAC = 2'b10, DONE = 2'b11;
    reg [1:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*)begin
        next_state = state;
        case(state)
            IDLE:begin
                if(start)begin
                    next_state = READ;
                end
            end
            READ:begin
                next_state = MAC;
            end
            MAC:begin
                if(i == IN_N-1)begin
                    next_state = DONE;
                end
            end
            DONE:begin
                next_state = IDLE;
            end
        endcase
    end

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
        end
        else begin
            case(state)
                IDLE:begin
                end
                READ:begin
                end
                MAC:begin
                end
                DONE:begin
                end
            endcase
        end
    end
endmodule