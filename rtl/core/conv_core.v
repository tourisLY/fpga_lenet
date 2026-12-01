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
endmodule