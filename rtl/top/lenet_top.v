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


    // region 信号定义

    // 启动信号
    wire conv1_ram_wr_en;
    wire conv1_ram_rd_en;
    wire pool1_ram_wr_en;
    wire pool1_ram_rd_en;
    wire conv2_ram_wr_en;
    wire conv2_ram_rd_en;
    wire pool2_ram_wr_en;
    wire pool2_ram_rd_en;
    wire fc1_ram_wr_en;
    wire fc1_ram_rd_en;
    wire fc2_ram_wr_en;
    wire fc2_ram_rd_en;
    wire fc3_ram_wr_en;
    wire fc3_ram_rd_en;
    // endregion 信号定义
    // region 模块例化
    img_preprocess #(
        .IN_W(IN_W),
        .IN_H(IN_H),
        .OUT_W(OUT_W),
        .OUT_H(OUT_H)
    ) u_img_preprocess (
        .clk(clk),
        .rst_n(rst_n),
        .i_frame_start(i_img_frame_start),
        .i_pix_valid(i_pix_valid),
        .i_pix_rgb(i_pix_rgb),

        .o_img_we(o_img_we),
        .o_img_addr(o_img_addr),
        .o_img_data(o_img_data),
        .o_img_ready(o_img_ready)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) u_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    lenet_ctrl #(
        .IMG_DEPTH(IMG_DEPTH),
        .IMG_ADDR_W(IMG_ADDR_W),
        .NUM_CLASSES(NUM_CLASSES),
        .CLASS_W(CLASS_W),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W)
    ) u_lenet_ctrl (
        .clk(clk),
        .rst_n(rst_n),
        .i_start(i_lenet_start),

        .o_busy(o_busy),
        .o_done(o_done),

        // ram接口
        .o_img_addr(img_addr),
        .i_img_data(img_data),

        // 分类结果
        .o_class(o_class),
        .o_class_valid(o_class_valid)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) conv1_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) pool1_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) conv2_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) pool2_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );
    
    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) fc1_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) fc2_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(IMG_ADDR_W)
    ) fc3_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(o_img_we),
        .wr_addr(o_img_addr),
        .wr_data(o_img_data),
        .rd_en(1'b0),
        .rd_addr(1'b0),
        .rd_data(img_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("conv1_w.hex")
    ) conv1_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("conv1_b.hex")
    ) conv1_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("conv2_w.hex")
    ) conv2_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("conv2_b.hex")
    ) conv2_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc1_w.hex")
    ) fc1_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc1_b.hex")
    ) fc1_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc2_w.hex")
    ) fc2_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc2_b.hex")
    ) fc2_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc3_w.hex")
    ) fc3_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(IMG_ADDR_W),
        .INIT_FILE("fc3_b.hex")
    ) fc3_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(rd_en),
        .rd_addr(wgt_addr),
        .rd_data(wgt_data)
    );
    // endregion 模块例化

endmodule