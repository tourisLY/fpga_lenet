//    RGB888 -> gray8
//    gray = (77R + 150G + 29B + 128) >> 8

module rgb2gray
(
   input  wire        i_valid,
   input  wire [23:0] i_rgb,
   output reg         o_valid,
   output reg  [7:0]  o_gray
);
   always @(*)begin
      if(i_valid)begin
         o_gray = (i_rgb[23:16]*77 + i_rgb[15:8]*150 + i_rgb[7:0]*29 + 128) >> 8;
         o_valid = 1'b1;
      end
      else begin
         o_gray = 8'd0;
         o_valid = 1'b0;
      end
   end
endmodule