//  累加
`include "nn_pkg.vh"

module mac
#(
    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W
)
(
    input wire clk,
    input wire rst_n,

    input wire i_valid,
    input wire i_clear,
    input wire signed [ACT_W-1:0] act_data,
    input wire signed [WGT_W-1:0] wgt_data,

    output reg signed [ACC_W-1:0] acc_data,
    output reg o_valid
);
    wire signed [ACT_W+WGT_W-1:0] mul_data;
    assign mul_data = act_data * wgt_data;
    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            acc_data <= 0;
            o_valid <= 0;
        end
        else if(i_valid)begin
            acc_data <= i_clear ? mul_data : acc_data + mul_data;
            o_valid <= 1;
        end
        else begin
            o_valid <= 0;
        end
    end
endmodule