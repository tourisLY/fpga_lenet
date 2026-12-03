//  整层卷积

`include "nn_pkg.vh"

module conv_layer #(
    parameter IC = 1, // 输入通道数
    parameter OC = 1, // 输出通道数
    parameter K = 3,  // 卷积核大小
    parameter H = 32, // 输入特征图高度
    parameter W = 32, // 输入特征图宽度

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter OH = H - K + 1, // 输出特征图高度
    parameter OW = W - K + 1, // 输出特征图宽度

    parameter IAW = (IC*H*W <= 1) ? 1 : $clog2(IC*H*W), // 输入地址宽度
    parameter WAW = (OC*IC*K*K <= 1) ? 1 : $clog2(OC*IC*K*K), // 权重地址宽度
    parameter BAW = (OC <= 1) ? 1 : $clog2(OC), // 偏置地址宽度
    parameter OAW = (OC*OH*OW <= 1) ? 1 : $clog2(OC*OH*OW), // 输出地址宽度
)(
    input wire clk,
    input wire rst_n,
    input wire start,

    output reg busy,
    output reg done,
    
    output wire i_rd_en,
    output wire [IAW-1:0] i_rd_addr,
    input wire signed [ACT_W-1:0] i_data,
    
    output wire w_rd_en,
    output wire [WAW-1:0] w_rd_addr,
    input wire signed [WGT_W-1:0] w_data,
    
    output wire b_rd_en,
    output wire [BAW-1:0] b_rd_addr,
    input wire signed [ACC_W-1:0] b_data,
    
    output reg o_wr_en,
    output reg [OAW-1:0] o_wr_addr,
    output reg signed [ACC_W-1:0] o_data,
);
endmodule