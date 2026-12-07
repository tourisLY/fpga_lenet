// nearest_sampler
//        -> rgb2gray
//        -> img_invert_quant
//        -> 写 img_ram

module img_preprocess
#(
    parameter IN_W  = 640,
    parameter IN_H  = 480,
    parameter OUT_W = 32,
    parameter OUT_H = 32
)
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


    wire sampler_valid;
    wire [23:0] sampler_rgb;
    wire [7:0] gray_data;
    wire signed [7:0] q_data;
    wire sampler_frame_done;
    wire gray_valid;
    wire q_valid;
    wire [9:0] img_addr;

    nearest_sampler #(
        .IN_W(IN_W),
        .IN_H(IN_H),
        .OUT_W(OUT_W),
        .OUT_H(OUT_H)
    ) u_nearest_sampler (
        .clk(clk),
        .rst_n(rst_n),
        .i_pix_valid(i_pix_valid),
        .i_pix_rgb(i_pix_rgb),
        .i_frame_start(i_frame_start),

        .o_valid(sampler_valid),
        .o_rgb(sampler_rgb),
        .o_addr(img_addr),
        .o_frame_done(sampler_frame_done)
    );

    rgb2gray u_rgb2gray (
        .i_valid(sampler_valid),
        .i_rgb(sampler_rgb),
        .o_valid(gray_valid),
        .o_gray(gray_data)
    );

    img_invert_quant u_img_invert_quant (
        .i_valid(gray_valid),
        .i_gray(gray_data),
        .o_valid(q_valid),
        .o_q(q_data)
    );

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            o_img_we <= 1'b0;
            o_img_addr <= 10'd0;
            o_img_data <= 8'd0;
            o_img_ready <= 1'b0;
        end
        else begin
            o_img_we <= q_valid;
            if(q_valid)begin
                o_img_addr <= img_addr;
                o_img_data <= q_data;
            end
            if(o_img_ready)begin
                o_img_ready <= 1'b0;
            end
            else if(sampler_frame_done)begin
                o_img_ready <= 1'b1;
            end
        end
    end
endmodule