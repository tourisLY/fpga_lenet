//    输入 RGB 像素流
//    根据 x/y 计数器选 32×32 个像素
//    输出被选中的 RGB + 目标地址
 module nearest_sampler #(
       parameter IN_W  = 640,
       parameter IN_H  = 480,
       parameter OUT_W = 32,
       parameter OUT_H = 32
   )(
       input  wire        clk,
       input  wire        rst_n,
       input  wire        i_pix_valid,
       input  wire [23:0] i_pix_rgb,
       input  wire        i_frame_start,

       output reg         o_valid,
       output reg  [23:0] o_rgb,
       output reg  [9:0]  o_addr,
       output reg         o_frame_done
   );
 endmodule