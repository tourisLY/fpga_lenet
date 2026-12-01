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

        .i_valid(relu_start),
        .in_data(acc),

        .o_valid(relu_done),
        .out_data(relu_out)
    );

    reg [IDX_W-1:0] idx_reg;
    reg [XAW-1:0] i;
    reg signed [ACC_W-1:0] acc;
    
    reg relu_start;
    wire relu_done;
    wire signed [ACT_W-1:0] relu_out;

    localparam IDLE = 3'b0, READ = 3'b1, MAC = 3'b10, DONE = 3'b11, WAIT = 3'b100;
    reg [2:0] state, next_state;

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
                next_state = WAIT;
            end
            WAIT:begin
                next_state = MAC;
            end
            MAC:begin
                if(i == IN_N-1)begin
                    next_state = DONE;
                end
                else begin
                    next_state = READ;
                end
            end
            DONE:begin
                if(relu_done)begin
                    next_state = IDLE;
                end
                else begin
                    next_state = DONE;
                end
            end
        endcase
    end

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            x_en <= 0;
            w_en <= 0;
            b_en <= 0;
            x_addr <= 0;
            w_addr <= 0;
            b_addr <= 0;
            idx_reg <= 0;
            i <= 0;
            acc <= 0;
            busy <= 0;
            done <= 0;
            relu_start <= 0;
        end
        else begin
            case(state)
                IDLE:begin
                    done <= 0;
                    busy <= 0;
                    x_en <= 0;
                    w_en <= 0;
                    b_en <= 0;
                    if(start)begin
                        i <= 0;
                        idx_reg <= idx;
                        acc <= 0;
                        busy <= 1;
                        done <= 0;
                    end
                end
                READ:begin
                    x_en <= 1;
                    w_en <= 1;
                    b_en <= 1;

                    x_addr <= i;
                    w_addr <= idx_reg * IN_N + i;
                    b_addr <= idx_reg;
                end
                WAIT:begin
                    x_en <= 0;
                    w_en <= 0;
                    b_en <= 0;
                end
                MAC:begin
                    
                    if(i == IN_N-1)begin
                        acc <= acc + x_data * w_data + b_data;
                    end
                    else begin
                        acc <= acc + x_data * w_data;
                    end
                    if(i == IN_N-1)begin
                        i <= 0;
                        relu_start <= 1;
                    end
                    else begin
                        i <= i + 1;
                    end
                end
                DONE:begin
                    relu_start <= 0;
                    if(relu_done)begin
                        done <= 1;
                        busy <= 0;
                        o_q <= relu_out;
                    end
                end
            endcase
        end
    end
endmodule