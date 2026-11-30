//  单神经元

`include "nn_pkg.vh"

module fc_neuron
#(
    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W

    parameter XAW = $clog2(ACT_W),
    parameter XWW = $clog2(WGT_W),
    parameter BAW = $clog2(ACC_W),

    parameter SHIFT = 8,
    parameter RELU = 1
)
(
    input wire clk,
    input wire rst_n,

    input wire i_valid,

    output reg x_en,
    output reg [XAW-1:0] x_addr,
    input wire signed [ACT_W-1:0] x_data,

    output reg w_en,
    output reg [XWW-1:0] w_addr,
    input wire signed [WGT_W-1:0] w_data,
);
endmodule