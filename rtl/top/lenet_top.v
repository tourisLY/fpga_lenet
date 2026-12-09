//  整网顶层

`include "lenet_pkg.vh"
`include "nn_pkg.vh"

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
    parameter IMG_ADDR_W = $clog2(IMG_DEPTH),

    parameter BUS_ADDR_W = 17
)
(
    input  wire clk,
    input  wire rst_n,

    // 图像输入
    input  wire        i_img_frame_start,
    input  wire        i_pix_valid,
    input  wire [23:0] i_pix_rgb,

    // 状态
    output wire        o_img_ready,
    output wire        o_busy,
    output wire        o_done,

    // 分类结果
    output wire [CLASS_W-1:0] o_class
);


    // region 信号定义
    // lenet信号
    reg lenet_start;
    wire lenet_busy;
    wire lenet_done;
    wire lenet_i_rd_en;
    wire [BUS_ADDR_W-1:0] lenet_i_rd_addr;
    reg signed [ACT_W-1:0] lenet_i_rd_data;
    wire lenet_o_rd_en;
    wire [BUS_ADDR_W-1:0] lenet_o_rd_addr;
    reg signed [ACT_W-1:0] lenet_o_rd_data;
    wire lenet_w_rd_en;
    wire [BUS_ADDR_W-1:0] lenet_w_rd_addr;
    reg signed [WGT_W-1:0] lenet_w_rd_data;
    wire lenet_b_rd_en;
    wire [BUS_ADDR_W-1:0] lenet_b_rd_addr;
    reg signed [ACC_W-1:0] lenet_b_rd_data;
    wire lenet_o_wr_en;
    wire [BUS_ADDR_W-1:0] lenet_o_wr_addr;
    wire [ACT_W-1:0] lenet_o_wr_data;
    wire [CLASS_W-1:0] lenet_class_id;
    wire [3:0] lenet_layer_sel;
    // img_ram
    wire img_ram_rd_en;
    wire [IMG_ADDR_W-1:0] img_ram_rd_addr;
    wire [ACT_W-1:0] img_ram_rd_data;
    // ram启动信号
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

    assign conv1_ram_wr_en = (lenet_layer_sel == 4'd1)? lenet_o_wr_en : 1'b0;
    assign conv1_ram_rd_en = (lenet_layer_sel == 4'd2)? lenet_i_rd_en : 1'b0;
    assign pool1_ram_wr_en = (lenet_layer_sel == 4'd2)? lenet_o_wr_en : 1'b0;
    assign pool1_ram_rd_en = (lenet_layer_sel == 4'd3)? lenet_i_rd_en : 1'b0;
    assign conv2_ram_wr_en = (lenet_layer_sel == 4'd3)? lenet_o_wr_en : 1'b0;
    assign conv2_ram_rd_en = (lenet_layer_sel == 4'd4)? lenet_i_rd_en : 1'b0;
    assign pool2_ram_wr_en = (lenet_layer_sel == 4'd4)? lenet_o_wr_en : 1'b0;
    assign pool2_ram_rd_en = (lenet_layer_sel == 4'd5)? lenet_i_rd_en : 1'b0;   
    assign fc1_ram_wr_en = (lenet_layer_sel == 4'd5)? lenet_o_wr_en : 1'b0;
    assign fc1_ram_rd_en = (lenet_layer_sel == 4'd6)? lenet_i_rd_en : 1'b0;
    assign fc2_ram_wr_en = (lenet_layer_sel == 4'd6)? lenet_o_wr_en : 1'b0;
    assign fc2_ram_rd_en = (lenet_layer_sel == 4'd7)? lenet_i_rd_en : 1'b0;
    assign fc3_ram_wr_en = (lenet_layer_sel == 4'd7)? lenet_o_wr_en : 1'b0;
    assign fc3_ram_rd_en = 1'b0;

    // rom启动信号
    wire conv1_rom_w_rd_en;
    wire conv1_rom_b_rd_en;
    wire conv2_rom_w_rd_en;
    wire conv2_rom_b_rd_en;
    wire fc1_rom_w_rd_en;
    wire fc1_rom_b_rd_en;
    wire fc2_rom_w_rd_en;
    wire fc2_rom_b_rd_en;
    wire fc3_rom_w_rd_en;
    wire fc3_rom_b_rd_en;

    assign conv1_rom_w_rd_en = (lenet_layer_sel == 4'd1)? lenet_w_rd_en : 1'b0;
    assign conv1_rom_b_rd_en = (lenet_layer_sel == 4'd1)? lenet_b_rd_en : 1'b0;
    assign conv2_rom_w_rd_en = (lenet_layer_sel == 4'd3)? lenet_w_rd_en : 1'b0;
    assign conv2_rom_b_rd_en = (lenet_layer_sel == 4'd3)? lenet_b_rd_en : 1'b0;
    assign fc1_rom_w_rd_en = (lenet_layer_sel == 4'd5)? lenet_w_rd_en : 1'b0;
    assign fc1_rom_b_rd_en = (lenet_layer_sel == 4'd5)? lenet_b_rd_en : 1'b0;
    assign fc2_rom_w_rd_en = (lenet_layer_sel == 4'd6)? lenet_w_rd_en : 1'b0;
    assign fc2_rom_b_rd_en = (lenet_layer_sel == 4'd6)? lenet_b_rd_en : 1'b0;
    assign fc3_rom_w_rd_en = (lenet_layer_sel == 4'd7)? lenet_w_rd_en : 1'b0;
    assign fc3_rom_b_rd_en = (lenet_layer_sel == 4'd7)? lenet_b_rd_en : 1'b0;

    // data信号
    // 这里的data是从里面获取的
    // 更加准确的说，rd是从ramrom里获取的，也就是给lenent赋值
    // wr是写回ramrom，所以是被lenet赋值的
    wire signed [ACT_W-1:0] conv1_i_rd_data;
    wire signed [WGT_W-1:0] conv1_w_rd_data;
    wire signed [ACC_W-1:0] conv1_b_rd_data;
    wire signed [ACT_W-1:0] conv1_o_wr_data;
    wire signed [ACT_W-1:0] pool1_i_rd_data;
    wire signed [ACT_W-1:0] pool1_o_wr_data;
    wire signed [ACT_W-1:0] conv2_i_rd_data;
    wire signed [WGT_W-1:0] conv2_w_rd_data;
    wire signed [ACC_W-1:0] conv2_b_rd_data;
    wire signed [ACT_W-1:0] conv2_o_wr_data;
    wire signed [ACT_W-1:0] pool2_i_rd_data;
    wire signed [ACT_W-1:0] pool2_o_wr_data;
    wire signed [ACT_W-1:0] fc1_i_rd_data;
    wire signed [WGT_W-1:0] fc1_w_rd_data;
    wire signed [ACC_W-1:0] fc1_b_rd_data;
    wire signed [ACT_W-1:0] fc1_o_wr_data;
    wire signed [ACT_W-1:0] fc2_i_rd_data;
    wire signed [WGT_W-1:0] fc2_w_rd_data;
    wire signed [ACC_W-1:0] fc2_b_rd_data;
    wire signed [ACT_W-1:0] fc2_o_wr_data;
    wire signed [ACT_W-1:0] fc3_i_rd_data;
    wire signed [WGT_W-1:0] fc3_w_rd_data;
    wire signed [ACC_W-1:0] fc3_b_rd_data;
    wire signed [ACT_W-1:0] fc3_o_wr_data;

    assign conv1_o_wr_data = lenet_o_wr_data;
    assign pool1_o_wr_data = lenet_o_wr_data;
    assign conv2_o_wr_data = lenet_o_wr_data;
    assign pool2_o_wr_data = lenet_o_wr_data;
    assign fc1_o_wr_data = lenet_o_wr_data;
    assign fc2_o_wr_data = lenet_o_wr_data;
    assign fc3_o_wr_data = lenet_o_wr_data;

    always @(*)begin
        case(lenet_layer_sel)
            4'd0: begin
                lenet_i_rd_data = 0;
                lenet_w_rd_data = 0;
                lenet_b_rd_data = 0;
            end
            4'd1: begin
                lenet_i_rd_data = img_ram_rd_data;
                lenet_w_rd_data = conv1_w_rd_data;
                lenet_b_rd_data = conv1_b_rd_data;
            end
            4'd2: begin
                lenet_i_rd_data = conv1_i_rd_data;
                lenet_w_rd_data = 0;
                lenet_b_rd_data = 0;
            end
            4'd3: begin
                lenet_i_rd_data = pool1_i_rd_data;
                lenet_w_rd_data = conv2_w_rd_data;
                lenet_b_rd_data = conv2_b_rd_data;
            end
            4'd4: begin
                lenet_i_rd_data = conv2_i_rd_data;
                lenet_w_rd_data = 0;
                lenet_b_rd_data = 0;
            end
            4'd5: begin
                lenet_i_rd_data = pool2_i_rd_data;
                lenet_w_rd_data = fc1_w_rd_data;
                lenet_b_rd_data = fc1_b_rd_data;
            end
            4'd6: begin
                lenet_i_rd_data = fc1_i_rd_data;
                lenet_w_rd_data = fc2_w_rd_data;
                lenet_b_rd_data = fc2_b_rd_data;
            end
            4'd7: begin
                lenet_i_rd_data = fc2_i_rd_data;
                lenet_w_rd_data = fc3_w_rd_data;
                lenet_b_rd_data = fc3_b_rd_data;
            end
            default:begin
                lenet_i_rd_data = 0;
                lenet_w_rd_data = 0;
                lenet_b_rd_data = 0;
            end
        endcase
    end
    
    // 地址定义
    localparam CONV1_AW   = $clog2(`CONV1_ELEMS);
    localparam POOL1_AW   = $clog2(`POOL1_ELEMS);
    localparam CONV2_AW   = $clog2(`CONV2_ELEMS);
    localparam POOL2_AW   = $clog2(`POOL2_ELEMS);
    localparam FC1_AW     = $clog2(`FC1_ELEMS);
    localparam FC2_AW     = $clog2(`FC2_ELEMS);
    localparam FC3_AW     = $clog2(`FC3_ELEMS);

    localparam CONV1_W_AW = $clog2(`CONV1_W_NUM);
    localparam CONV1_B_AW = $clog2(`CONV1_B_NUM);
    localparam CONV2_W_AW = $clog2(`CONV2_W_NUM);
    localparam CONV2_B_AW = $clog2(`CONV2_B_NUM);
    localparam FC1_W_AW   = $clog2(`FC1_W_NUM);
    localparam FC1_B_AW   = $clog2(`FC1_B_NUM);
    localparam FC2_W_AW   = $clog2(`FC2_W_NUM);
    localparam FC2_B_AW   = $clog2(`FC2_B_NUM);
    localparam FC3_W_AW   = $clog2(`FC3_W_NUM);
    localparam FC3_B_AW   = $clog2(`FC3_B_NUM);

    wire [CONV1_AW-1:0] conv1_i_rd_addr;
    wire [CONV1_W_AW-1:0] conv1_w_rd_addr;
    wire [CONV1_B_AW-1:0] conv1_b_rd_addr;
    wire [CONV1_AW-1:0] conv1_o_wr_addr;
    wire [POOL1_AW-1:0] pool1_i_rd_addr;
    wire [POOL1_AW-1:0] pool1_o_wr_addr;
    wire [CONV2_AW-1:0] conv2_i_rd_addr;
    wire [CONV2_W_AW-1:0] conv2_w_rd_addr;
    wire [CONV2_B_AW-1:0] conv2_b_rd_addr;
    wire [CONV2_AW-1:0] conv2_o_wr_addr;
    wire [POOL2_AW-1:0] pool2_i_rd_addr;
    wire [POOL2_AW-1:0] pool2_o_wr_addr;
    wire [FC1_AW-1:0] fc1_i_rd_addr;
    wire [FC1_W_AW-1:0] fc1_w_rd_addr;
    wire [FC1_B_AW-1:0] fc1_b_rd_addr;
    wire [FC1_AW-1:0] fc1_o_wr_addr;
    wire [FC2_AW-1:0] fc2_i_rd_addr;
    wire [FC2_W_AW-1:0] fc2_w_rd_addr;
    wire [FC2_B_AW-1:0] fc2_b_rd_addr;
    wire [FC2_AW-1:0] fc2_o_wr_addr;
    wire [FC3_AW-1:0] fc3_i_rd_addr;
    wire [FC3_W_AW-1:0] fc3_w_rd_addr;
    wire [FC3_B_AW-1:0] fc3_b_rd_addr;
    wire [FC3_AW-1:0] fc3_o_wr_addr;

    assign conv1_i_rd_addr = lenet_i_rd_addr[CONV1_AW-1:0];
    assign conv1_w_rd_addr = lenet_w_rd_addr[CONV1_W_AW-1:0];
    assign conv1_b_rd_addr = lenet_b_rd_addr[CONV1_B_AW-1:0];
    assign conv1_o_wr_addr = lenet_o_wr_addr[CONV1_AW-1:0];
    assign pool1_i_rd_addr = lenet_i_rd_addr[POOL1_AW-1:0];
    assign pool1_o_wr_addr = lenet_o_wr_addr[POOL1_AW-1:0];
    assign conv2_i_rd_addr = lenet_i_rd_addr[CONV2_AW-1:0];
    assign conv2_w_rd_addr = lenet_w_rd_addr[CONV2_W_AW-1:0];
    assign conv2_b_rd_addr = lenet_b_rd_addr[CONV2_B_AW-1:0];
    assign conv2_o_wr_addr = lenet_o_wr_addr[CONV2_AW-1:0];
    assign pool2_i_rd_addr = lenet_i_rd_addr[POOL2_AW-1:0];
    assign pool2_o_wr_addr = lenet_o_wr_addr[POOL2_AW-1:0];
    assign fc1_i_rd_addr = lenet_i_rd_addr[FC1_AW-1:0];
    assign fc1_w_rd_addr = lenet_w_rd_addr[FC1_W_AW-1:0];
    assign fc1_b_rd_addr = lenet_b_rd_addr[FC1_B_AW-1:0];
    assign fc1_o_wr_addr = lenet_o_wr_addr[FC1_AW-1:0];
    assign fc2_i_rd_addr = lenet_i_rd_addr[FC2_AW-1:0];
    assign fc2_w_rd_addr = lenet_w_rd_addr[FC2_W_AW-1:0];
    assign fc2_b_rd_addr = lenet_b_rd_addr[FC2_B_AW-1:0];
    assign fc2_o_wr_addr = lenet_o_wr_addr[FC2_AW-1:0];
    assign fc3_i_rd_addr = lenet_i_rd_addr[FC3_AW-1:0];
    assign fc3_w_rd_addr = lenet_w_rd_addr[FC3_W_AW-1:0];
    assign fc3_b_rd_addr = lenet_b_rd_addr[FC3_B_AW-1:0];
    assign fc3_o_wr_addr = lenet_o_wr_addr[FC3_AW-1:0];

    // img预处理和ram通信
    wire o_img_we;
    wire [IMG_ADDR_W-1:0] o_img_addr;
    wire [ACT_W-1:0] o_img_data;
    wire [ACT_W-1:0] img_data;

    assign img_ram_rd_en = (lenet_layer_sel == 4'd1)? lenet_i_rd_en : 1'b0;
    assign img_ram_rd_addr = lenet_i_rd_addr[IMG_ADDR_W-1:0];

    // 直接和接口互动的端口
    reg [CLASS_W-1:0] class_latch;
    reg busy_r,done_r;

    assign o_class = class_latch;
    assign o_busy = busy_r;
    assign o_done = done_r;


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
        .rd_en(img_ram_rd_en),
        .rd_addr(img_ram_rd_addr),
        .rd_data(img_ram_rd_data)
    );

    lenet_ctrl #(
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .NUM_CLASSES(NUM_CLASSES),
        .CLASS_W(CLASS_W)
    ) u_lenet_ctrl (
        .clk(clk),
        .rst_n(rst_n),
        .start(lenet_start),

        .busy(lenet_busy),
        .done(lenet_done),

        .i_rd_en(lenet_i_rd_en),
        .i_rd_addr(lenet_i_rd_addr),
        .i_data(lenet_i_rd_data),

        .w_rd_en(lenet_w_rd_en),
        .w_rd_addr(lenet_w_rd_addr),
        .w_data(lenet_w_rd_data),

        .b_rd_en(lenet_b_rd_en),
        .b_rd_addr(lenet_b_rd_addr),
        .b_data(lenet_b_rd_data),

        .o_wr_en(lenet_o_wr_en),
        .o_wr_addr(lenet_o_wr_addr),
        .o_data(lenet_o_wr_data),

        .class_id(lenet_class_id),
        .layer_sel(lenet_layer_sel)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(CONV1_AW)
    ) conv1_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(conv1_ram_wr_en),
        .wr_addr(conv1_o_wr_addr),
        .wr_data(conv1_o_wr_data),
        .rd_en(conv1_ram_rd_en),
        .rd_addr(conv1_i_rd_addr),
        .rd_data(conv1_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(POOL1_AW)
    ) pool1_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(pool1_ram_wr_en),
        .wr_addr(pool1_o_wr_addr),
        .wr_data(pool1_o_wr_data),
        .rd_en(pool1_ram_rd_en),
        .rd_addr(pool1_i_rd_addr),
        .rd_data(pool1_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(CONV2_AW)
    ) conv2_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(conv2_ram_wr_en),
        .wr_addr(conv2_o_wr_addr),
        .wr_data(conv2_o_wr_data),
        .rd_en(conv2_ram_rd_en),
        .rd_addr(conv2_i_rd_addr),
        .rd_data(conv2_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(POOL2_AW)
    ) pool2_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(pool2_ram_wr_en),
        .wr_addr(pool2_o_wr_addr),
        .wr_data(pool2_o_wr_data),
        .rd_en(pool2_ram_rd_en),
        .rd_addr(pool2_i_rd_addr),
        .rd_data(pool2_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(FC1_AW)
    ) fc1_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fc1_ram_wr_en),
        .wr_addr(fc1_o_wr_addr),
        .wr_data(fc1_o_wr_data),
        .rd_en(fc1_ram_rd_en),
        .rd_addr(fc1_i_rd_addr),
        .rd_data(fc1_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(FC2_AW)
    ) fc2_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fc2_ram_wr_en),
        .wr_addr(fc2_o_wr_addr),
        .wr_data(fc2_o_wr_data),
        .rd_en(fc2_ram_rd_en),
        .rd_addr(fc2_i_rd_addr),
        .rd_data(fc2_i_rd_data)
    );

    ram_sync #(
        .DATA_W(ACT_W),
        .ADDR_W(FC3_AW)
    ) fc3_img_ram (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fc3_ram_wr_en),
        .wr_addr(fc3_o_wr_addr),
        .wr_data(fc3_o_wr_data),
        .rd_en(fc3_ram_rd_en),
        .rd_addr(fc3_i_rd_addr),
        .rd_data(fc3_i_rd_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(CONV1_W_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/conv1_w.mem")
    ) conv1_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(conv1_rom_w_rd_en),
        .rd_addr(conv1_w_rd_addr),
        .rd_data(conv1_w_rd_data)
    );

    rom_sync #(
        .DATA_W(ACC_W),
        .ADDR_W(CONV1_B_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/conv1_b.mem")
    ) conv1_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(conv1_rom_b_rd_en),
        .rd_addr(conv1_b_rd_addr),
        .rd_data(conv1_b_rd_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(CONV2_W_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/conv2_w.mem")
    ) conv2_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(conv2_rom_w_rd_en),
        .rd_addr(conv2_w_rd_addr),
        .rd_data(conv2_w_rd_data)
    );

    rom_sync #(
        .DATA_W(ACC_W),
        .ADDR_W(CONV2_B_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/conv2_b.mem")
    ) conv2_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(conv2_rom_b_rd_en),
        .rd_addr(conv2_b_rd_addr),
        .rd_data(conv2_b_rd_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(FC1_W_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc1_w.mem")
    ) fc1_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc1_rom_w_rd_en),
        .rd_addr(fc1_w_rd_addr),
        .rd_data(fc1_w_rd_data)
    );

    rom_sync #(
        .DATA_W(ACC_W),
        .ADDR_W(FC1_B_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc1_b.mem")
    ) fc1_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc1_rom_b_rd_en),
        .rd_addr(fc1_b_rd_addr),
        .rd_data(fc1_b_rd_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(FC2_W_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc2_w.mem")
    ) fc2_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc2_rom_w_rd_en),
        .rd_addr(fc2_w_rd_addr),
        .rd_data(fc2_w_rd_data)
    );

    rom_sync #(
        .DATA_W(ACC_W),
        .ADDR_W(FC2_B_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc2_b.mem")
    ) fc2_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc2_rom_b_rd_en),
        .rd_addr(fc2_b_rd_addr),
        .rd_data(fc2_b_rd_data)
    );

    rom_sync #(
        .DATA_W(WGT_W),
        .ADDR_W(FC3_W_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc3_w.mem")
    ) fc3_w_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc3_rom_w_rd_en),
        .rd_addr(fc3_w_rd_addr),
        .rd_data(fc3_w_rd_data)
    );

    rom_sync #(
        .DATA_W(ACC_W),
        .ADDR_W(FC3_B_AW),
        .INIT_FILE("C:/A-Work-Storage/lenet/data/lenet/fc3_b.mem")
    ) fc3_b_rom (
        .clk(clk),
        .rst_n(rst_n),
        .rd_en(fc3_rom_b_rd_en),
        .rd_addr(fc3_b_rd_addr),
        .rd_data(fc3_b_rd_data)
    );
    // endregion 模块例化
    // region 状态机
    localparam IDLE = 3'b000, WAIT_IMG = 3'b001, LENET_START = 3'b010, DONE = 3'b011, RUN = 3'b100;
    reg [2:0] state, next_state;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    always @(*) begin
        case(state)
            IDLE: begin
                if(i_img_frame_start) begin
                    next_state = WAIT_IMG;
                end else begin
                    next_state = IDLE;
                end
            end
            WAIT_IMG: begin
                if(o_img_ready) begin
                    next_state = LENET_START;
                end else begin
                    next_state = WAIT_IMG;
                end
            end
            LENET_START: begin
                next_state = RUN;
            end
            RUN: begin
                if(lenet_done) begin
                    next_state = DONE;
                end else begin
                    next_state = RUN;
                end
            end
            DONE: begin
                next_state = IDLE;
            end
            default: begin
                next_state = IDLE;
            end
        endcase
    end

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            lenet_start <= 1'b0;
            class_latch <= {CLASS_W{1'b0}};
            busy_r <= 1'b0;
            done_r <= 1'b0;

        end
        else begin
            case(state)
                IDLE: begin
                    busy_r <= 1'b0;
                    done_r <= 1'b0;
                    if(i_img_frame_start)begin
                        busy_r <= 1'b1;
                        done_r <= 1'b0;
                    end
                    else begin
                        busy_r <= 1'b0;
                        done_r <= 1'b0;
                    end
                end
                WAIT_IMG: begin
                    lenet_start <= 1'b0;
                end
                LENET_START: begin
                    lenet_start <= 1'b1;
                end
                RUN: begin
                    lenet_start <= 1'b0;
                    if(lenet_done)begin
                        class_latch <= lenet_class_id;
                    end
                end
                DONE: begin
                    busy_r <= 1'b0;
                    done_r <= 1'b1;
                end
            endcase
        end
    end
    // endregion 状态机

endmodule