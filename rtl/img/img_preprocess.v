// nearest_sampler
//        -> rgb2gray
//        -> img_invert_quant
//        -> 写 img_ram

module img_preprocess
(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        i_frame_start,
    input  wire        i_pix_valid,
    input  wire [23:0] i_pix_rgb,

    output reg         o_img_we,
    output reg  [9:0]  o_img_addr,
    output reg signed [7:0] o_img_data,
    output reg         o_img_ready
);

    nearest_sampler #(
        .IN_W(640),
        .IN_H(480),
        .OUT_W(32),
        .OUT_H(32)
    ) u_nearest_sampler (
        .clk(),
        .rst_n(),
        .i_pix_valid(),
        .i_pix_rgb(),
        .i_frame_start(),

        .o_valid(),
        .o_rgb(),
        .o_addr(),
        .o_frame_done()
    );

    rgb2gray u_rgb2gray (
        .i_valid(),
        .i_rgb(),
        .o_valid(),
        .o_gray()
    );

    img_invert_quant u_img_invert_quant (
        .i_valid(),
        .i_gray(),
        .o_valid(),
        .o_q()
    );
endmodule