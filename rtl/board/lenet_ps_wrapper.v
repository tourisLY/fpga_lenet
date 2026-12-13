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

    // Image BRAM read port (256 x 32-bit words = 1024 bytes)
    output reg        bram_en,
    output reg  [9:0] bram_addr,
    input  wire [31:0] bram_dout,

    output wire [4:0] status
);

    localparam IDLE      = 3'd0;
    localparam START     = 3'd1;
    localparam SEND      = 3'd2;
    localparam WAIT_DONE = 3'd3;
    localparam DONE      = 3'd4;
    localparam LOAD      = 3'd5;
    localparam LOAD_WAIT = 3'd6;
    localparam LOAD_CAP  = 3'd7;

    reg [2:0] state;
    reg [10:0] pix_cnt;
    reg [7:0] load_cnt;

    reg        img_frame_start;
    reg        pix_valid;
    reg [23:0] pix_rgb;

    reg [3:0] class_latch;
    reg       done_reg;
    reg       start_d;

    // Local copy of the 32x32 image, loaded from the AXI BRAM.
    reg [7:0] img_mem [0:1023];

    wire start_pulse = start & ~start_d;

    wire o_img_ready;
    wire o_busy;
    wire o_done;
    wire [3:0] o_class;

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

    assign status = {class_latch, done_reg};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= IDLE;
            pix_cnt         <= 11'd0;
            load_cnt        <= 8'd0;
            img_frame_start <= 1'b0;
            pix_valid       <= 1'b0;
            pix_rgb         <= 24'd0;
            class_latch     <= 4'd0;
            done_reg        <= 1'b0;
            start_d         <= 1'b0;
            bram_en         <= 1'b0;
            bram_addr       <= 10'd0;
        end else begin
            start_d <= start;
            bram_en <= 1'b0;

            case (state)
                IDLE: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    if (start_pulse) begin
                        pix_cnt     <= 11'd0;
                        load_cnt    <= 8'd0;
                        done_reg    <= 1'b0;
                        class_latch <= 4'd0;
                        state       <= LOAD;
                    end
                end

                LOAD: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    bram_en         <= 1'b1;
                    bram_addr       <= {load_cnt, 2'b00};
                    state           <= LOAD_WAIT;
                end

                LOAD_WAIT: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    state           <= LOAD_CAP;
                end

                LOAD_CAP: begin
                    img_frame_start <= 1'b0;
                    pix_valid       <= 1'b0;
                    img_mem[{load_cnt, 2'b00}] <= bram_dout[7:0];
                    img_mem[{load_cnt, 2'b01}] <= bram_dout[15:8];
                    img_mem[{load_cnt, 2'b10}] <= bram_dout[23:16];
                    img_mem[{load_cnt, 2'b11}] <= bram_dout[31:24];
                    if (load_cnt == 8'd255) begin
                        state <= START;
                    end else begin
                        load_cnt <= load_cnt + 1'b1;
                        state    <= LOAD;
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
                        img_mem[pix_cnt[9:0]],
                        img_mem[pix_cnt[9:0]],
                        img_mem[pix_cnt[9:0]]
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
                        load_cnt    <= 8'd0;
                        done_reg    <= 1'b0;
                        class_latch <= 4'd0;
                        state       <= LOAD;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
