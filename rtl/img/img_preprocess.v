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
endmodule