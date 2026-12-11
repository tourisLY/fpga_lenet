//  上板顶层（第一版打样）
//
//  作用：
//    1. 把板子上的 200MHz 差分时钟变成内部 clk
//    2. 用 key 启动一次 32x32 图像推理
//    3. 从 data/img/test_32x32.mem 读一张测试图
//    4. 把图像按 RGB 像素流送给 lenet_top
//    5. o_done 时锁存分类结果，点亮 LED
//
//  注意：
//    - 这是“第一版最小可运行打样”，不是最终板级顶层
//    - 先不接 UART 收图、摄像头、PS、网口
//    - uart_tx 暂时拉高，后面再接 UART 发送 class
//    - 测试图是 32x32 原始灰度，lenet_top 内部会做反相和量化
//    - 按下 key 启动一次；key 低有效，暂时没有做消抖

`timescale 1ns / 1ps

module lenet_board_top (
    input  wire sys_clk_p,
    input  wire sys_clk_n,

    input  wire key,        // active-low，按下为 0
    input  wire uart_rx,    // 第一版不用
    output wire uart_tx,    // 第一版不发送，固定空闲高电平
    output wire led         // active-high，完成后点亮
);

    // -------------------------------------------------------------------------
    // 时钟：200MHz 差分输入
    // -------------------------------------------------------------------------
    wire clk_ibuf;
    wire clk;

    IBUFDS #(
        .DIFF_TERM("FALSE"),
        .IOSTANDARD("DIFF_SSTL12")
    ) u_ibufds (
        .I (sys_clk_p),
        .IB(sys_clk_n),
        .O (clk_ibuf)
    );

    BUFG u_bufg (
        .I(clk_ibuf),
        .O(clk)
    );

    // 第一版直接使用 200MHz。
    // 如果后面时序不收敛，再在这里加 MMCM/PLL 降到 100MHz。
    // wire clk_100m;
    // clk_wiz_0 u_clk_wiz (...);

    // -------------------------------------------------------------------------
    // 复位同步：key 低有效，异步复位、同步释放
    // -------------------------------------------------------------------------
    reg [3:0] rst_sync;
    always @(posedge clk or negedge key) begin
        if (!key) begin
            rst_sync <= 4'b0000;
        end else begin
            rst_sync <= {rst_sync[2:0], 1'b1};
        end
    end

    wire rst_n_sync = rst_sync[3];

    // -------------------------------------------------------------------------
    // key 同步 + 下降沿检测
    // 注意：这里只是打样，没有做按键消抖
    // -------------------------------------------------------------------------
    reg key_d0, key_d1, key_d2;
    always @(posedge clk or negedge rst_n_sync) begin
        if (!rst_n_sync) begin
            key_d0 <= 1'b1;
            key_d1 <= 1'b1;
            key_d2 <= 1'b1;
        end else begin
            key_d0 <= key;
            key_d1 <= key_d0;
            key_d2 <= key_d1;
        end
    end

    wire key_press = key_d2 & ~key_d1;   // 1 = 检测到按下

    // -------------------------------------------------------------------------
    // 测试图像 ROM
    // 1024 x 8bit，32x32 原始灰度
    // 文件路径是相对于 Vivado 运行目录的，合成前要确认能找到
    // -------------------------------------------------------------------------
    reg [7:0] test_img [0:1023];

    initial begin
        $readmemh("C:/A-Work-Storage/lenet/data/img/test_32x32.mem", test_img);
    end

    // -------------------------------------------------------------------------
    // 图像发送状态机
    // -------------------------------------------------------------------------
    localparam IDLE      = 3'd0;
    localparam START     = 3'd1;
    localparam SEND      = 3'd2;
    localparam WAIT_DONE = 3'd3;
    localparam DONE      = 3'd4;

    reg [2:0] state;
    reg [10:0] pix_cnt;

    reg        img_frame_start;
    reg        pix_valid;
    reg [23:0] pix_rgb;

    reg [3:0] class_latch;
    reg       led_r;

    wire o_img_ready;
    wire o_busy;
    wire o_done;
    wire [3:0] o_class;

    // 第一版先不接 UART 接收
    wire unused_uart_rx = uart_rx;
    assign uart_tx = 1'b1;

    // -------------------------------------------------------------------------
    // lenet_top：第一版固定 32x32
    // -------------------------------------------------------------------------
    lenet_top #(
        .IN_W(32),
        .IN_H(32),
        .OUT_W(32),
        .OUT_H(32)
    ) u_lenet_top (
        .clk(clk),
        .rst_n(rst_n_sync),

        .i_img_frame_start(img_frame_start),
        .i_pix_valid(pix_valid),
        .i_pix_rgb(pix_rgb),

        .o_img_ready(o_img_ready),
        .o_busy(o_busy),
        .o_done(o_done),
        .o_class(o_class)
    );

    // -------------------------------------------------------------------------
    // 状态机
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n_sync) begin
        if (!rst_n_sync) begin
            state           <= IDLE;
            pix_cnt         <= 11'd0;
            img_frame_start <= 1'b0;
            pix_valid       <= 1'b0;
            pix_rgb         <= 24'd0;
            class_latch     <= 4'd0;
            led_r           <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    led_r           <= 1'b0;
                    if (key_press) begin
                        pix_cnt <= 11'd0;
                        state   <= START;
                    end
                end

                START: begin
                    img_frame_start <= 1'b1;   // 单拍启动
                    pix_valid       <= 1'b0;
                    state           <= SEND;
                end

                SEND: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b1;
                    pix_rgb         <= {
                        test_img[pix_cnt[9:0]],
                        test_img[pix_cnt[9:0]],
                        test_img[pix_cnt[9:0]]
                    };

                    if (pix_cnt == 11'd1023) begin
                        // Keep pix_valid high for one more cycle so the
                        // downstream sampler can capture the last pixel.
                        pix_cnt <= 11'd0;
                        state   <= WAIT_DONE;
                    end else begin
                        pix_cnt <= pix_cnt + 1'b1;
                    end
                end

                WAIT_DONE: begin
                    pix_valid <= 1'b0;
                    if (o_done) begin
                        class_latch <= o_class;
                        led_r       <= 1'b1;
                        state       <= DONE;
                    end
                end

                DONE: begin
                    // 结果已经锁存，LED 保持点亮
                    // 再按一次 key 可以重新跑一遍
                    if (key_press) begin
                        pix_cnt <= 11'd0;
                        state   <= START;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

    assign led = led_r;

    // -------------------------------------------------------------------------
    // 以后可以在这里加：
    //   1. UART 发送 class 字符串
    //   2. UART 接收 32x32 图像
    //   3. ILA 观察 o_done / o_class / layer_sel
    // -------------------------------------------------------------------------

endmodule
