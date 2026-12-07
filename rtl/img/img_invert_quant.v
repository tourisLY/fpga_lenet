
//    inv = 255 - gray
//    q   = inv >> 1
module img_invert_quant
(
   input  wire        i_valid,
   input  wire [7:0]  i_gray,
   output reg         o_valid,
   output reg signed [7:0]  o_q
);
    always @(*)begin
        if(i_valid)begin
            o_q = (255 - i_gray) >> 1;
            o_valid = 1'b1;
        end
        else begin
            o_q = 8'd0;
            o_valid = 1'b0;
        end
    end
endmodule