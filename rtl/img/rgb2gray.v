//    RGB888 -> gray8
//    gray = (77R + 150G + 29B + 128) >> 8

module rgb2gray
(
   input  wire        i_valid,
   input  wire [23:0] i_rgb,
   output reg         o_valid,
   output reg  [7:0]  o_gray
);
endmodule