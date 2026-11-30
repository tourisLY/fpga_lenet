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
    output reg [XWW-1:0] w_addr,
    input wire signed [WGT_W-1:0] w_data,

    output reg b_en,
    output reg [BAW-1:0] b_addr,
    input wire signed [ACC_W-1:0] b_data

    output reg [ACT_W-1:0] o_q,
);
endmodule