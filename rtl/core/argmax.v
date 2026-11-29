//  取最大类
`include "nn_pkg.vh"

module argmax
#(
    parameter IN_W = `ACT_W,
    parameter CLASS_NUM = 10
)
(
    input wire clk,
    input wire rst_n,

    input wire i_valid,
    input wire signed [CLASS_NUM*IN_W-1:0] i_vals,

    output reg o_valid,
    output reg [$clog2(CLASS_NUM)-1:0] o_idx
);
endmodule