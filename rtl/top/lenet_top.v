//  整网顶层

`include "lenet_pkg.v"

module lenet_top 
#(
    parameter IN_W  = 640,
    parameter IN_H  = 480,

    // 这里的out为经过图像处理之后的out
    parameter OUT_W = `LENET_IN_W,
    parameter OUT_H = `LENET_IN_H,

    parameter NUM_CLASSES = `LENET_NUM_CLASSES,
    parameter CLASS_W = (NUM_CLASSES < 1) ? 1 : $clog2(NUM_CLASSES),

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter IMG_DEPTH = OUT_W * OUT_H,
    parameter IMG_ADDR_W = $clog2(IMG_DEPTH)

    parameter BUS_ADDR_W = 17
)
(
    input  wire clk,
    input  wire rst_n,

    // 图像输入
    input  wire        i_img_frame_start,
    input  wire        i_pix_valid,
    input  wire [23:0] i_pix_rgb,

    // LeNet 启动
    input  wire        i_lenet_start,

    // 状态
    output wire        o_img_ready,
    output wire        o_busy,
    output wire        o_done,

    // 分类结果
    output wire [CLASS_W-1:0] o_class,
    output wire        o_class_valid
);
endmodule