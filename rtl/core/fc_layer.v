//  全连接层

`include "nn_pkg.vh"

module fc_layer
#(
    parameter IN_N = 400,
    parameter OUT_N = 120,

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter XAW = $clog2(IN_N),
    parameter OAW = $clog2(OUT_N),
    parameter WAW = $clog2(IN_N * OUT_N),
    parameter BAW = OAW,
    parameter IDX_W = OAW,

    parameter SHIFT = 8,
    parameter RELU = 1
)
(
    input wire clk,
    input wire rst_n,

    input wire start,
    output reg busy,
    output reg done,

    output wire x_en,
    output wire [XAW-1:0] x_addr,
    input wire signed [ACT_W-1:0] x_data,

    output wire w_en,
    output wire [WAW-1:0] w_addr,
    input wire signed [WGT_W-1:0] w_data,
    
    output wire b_en,
    output wire [BAW-1:0] b_addr,
    input wire signed [ACC_W-1:0] b_data,

    output reg o_wr_en,
    output reg [OAW-1:0] o_wr_addr,
    output reg signed [ACT_W-1:0] o_wr_data
);

    reg fc_start,fc_had_run;
    wire fc_busy,fc_done;
    wire signed [ACT_W-1:0] fc_o_q;

    reg [IDX_W-1:0] idx;

    fc_neuron #(
        .IN_N(IN_N),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .XAW(XAW),
        .WAW(WAW),
        .BAW(BAW),
        .IDX_W(IDX_W),
        .SHIFT(SHIFT),
        .RELU(RELU)
    ) u_fc_neuron (
        .clk(clk),
        .rst_n(rst_n),

        .start(fc_start),
        .idx(idx),
        .busy(fc_busy),
        .done(fc_done),

        .x_en(x_en),
        .x_addr(x_addr),
        .x_data(x_data),

        .w_en(w_en),
        .w_addr(w_addr),
        .w_data(w_data),

        .b_en(b_en),
        .b_addr(b_addr),
        .b_data(b_data),

        .o_q(fc_o_q)
    );
    localparam IDLE = 2'b00, CALC = 2'b01, WRITE = 2'b10, DONE = 2'b11;
    reg [1:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    always @(*)begin
        case (state)
            IDLE:begin 
                if(start)next_state = CALC;
                else next_state = IDLE;
            end
            CALC:begin
                if(fc_done)next_state = WRITE;
                else next_state = CALC;
            end
            WRITE: begin
                if(idx == OUT_N-1)next_state = DONE;
                else next_state = CALC;
            end
            DONE: next_state = IDLE;
            default: next_state = IDLE;
        endcase 
    end

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            busy <= 0;
            done <= 0;
            fc_start <= 0;
            fc_had_run <= 0;
            idx <= 0;
            o_wr_en <= 0;
            o_wr_addr <= 0;
            o_wr_data <= 0;

        end
        else begin
            case(state)
                IDLE:begin
                    busy <= 0;
                    done <= 0;
                    fc_start <= 0;
                    fc_had_run <= 0;
                    idx <= 0;
                    o_wr_en <= 0;
                    if(start)begin
                        busy <= 1;
                        done <= 0;
                    end
                end
                CALC:begin
                    o_wr_en <= 0;
                    if(fc_had_run == 0)begin
                        fc_start <= 1;
                        fc_had_run <= 1;
                    end
                    else begin
                        fc_start <= 0;
                    end
                end
                WRITE:begin
                    fc_had_run <= 0;
                    o_wr_en <= 1;
                    o_wr_addr <= idx;
                    o_wr_data <= fc_o_q;
                    if(idx == OUT_N-1)begin
                        idx <= 0;
                    end
                    else begin
                        idx <= idx + 1;
                    end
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