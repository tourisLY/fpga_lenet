
//    inv = 255 - gray
//    q   = inv >> 1
module img_invert_quant
(
   input  wire        i_valid,
   input  wire [7:0]  i_gray,
   output reg         o_valid,
   output reg  [7:0]  o_q
);
endmodule