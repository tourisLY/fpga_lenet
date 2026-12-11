//  PS 控制版 LeNet 包装模块
//
//  给 Block Design 使用：
//    - 时钟、复位由 PS 提供
//    - start 由 AXI GPIO 写
//    - status = {class_id[3:0], done}
//
//  第一版内部仍然使用一张 32x32 测试图，不接收网口图像。
//  后面做图像传输时，再把这个模块换成带 AXI-Stream 的版本。

`timescale 1ns / 1ps

module lenet_ps_wrapper (
    input  wire       clk,
    input  wire       rst_n,

    input  wire       start,
    output wire [4:0] status
);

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
    reg       done_reg;
    reg       start_d;

    wire start_pulse = start & ~start_d;

    wire o_img_ready;
    wire o_busy;
    wire o_done;
    wire [3:0] o_class;

    // 32x32 测试图，1024 x 8bit 原始灰度
    reg [7:0] test_img [0:1023];

    initial begin
        $readmemh("C:/A-Work-Storage/lenet/data/img/test_32x32.mem", test_img);
    end

    lenet_top #(
        .IN_W(32),
        .IN_H(32),
        .OUT_W(32),
        .OUT_H(32)
    ) u_lenet_top (
        .clk(clk),
        .rst_n(rst_n),

        .i_img_frame_start(img_frame_start),
        .i_pix_valid(pix_valid),
        .i_pix_rgb(pix_rgb),

        .o_img_ready(o_img_ready),
        .o_busy(o_busy),
        .o_done(o_done),
        .o_class(o_class)
    );

    // Debug status while not done:
    //   status[0]   = done
    //   status[3:1] = state
    //   status[4]   = start_d
    assign status = done_reg ? {class_latch, done_reg}
                             : {start_d, state, done_reg};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= IDLE;
            pix_cnt         <= 11'd0;
            img_frame_start <= 1'b0;
            pix_valid       <= 1'b0;
            pix_rgb         <= 24'd0;
            class_latch     <= 4'd0;
            done_reg        <= 1'b0;
            start_d         <= 1'b0;
        end else begin
            start_d <= start;

            case (state)
                IDLE: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    if (start_pulse) begin
                        pix_cnt     <= 11'd0;
                        done_reg    <= 1'b0;
                        class_latch <= 4'd0;
                        state       <= START;
                    end
                end

                START: begin
                    img_frame_start <= 1'b1;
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
                        done_reg    <= 1'b1;
                        state       <= DONE;
                    end
                end

                DONE: begin
                    if (start_pulse) begin
                        pix_cnt     <= 11'd0;
                        done_reg    <= 1'b0;
                        class_latch <= 4'd0;
                        state       <= START;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
