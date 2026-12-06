//  取最大类
`include "nn_pkg.vh"

module argmax
#(
    parameter IN_W = `ACT_W,
    parameter CLASS_NUM = 10
)
(
    input wire clk,
    input wire rst_n,

    input wire i_valid,
    input wire signed [CLASS_NUM*IN_W-1:0] i_vals,

    output reg o_valid,
    output reg [$clog2(CLASS_NUM)-1:0] o_idx
);
    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            o_valid <= 1'b0;
            o_idx <= {$clog2(CLASS_NUM){1'b0}};
        end
        else if(i_valid) begin
            o_valid <= 1'b1;
            o_idx <= argmax_func(i_vals);
        end
        else begin
            o_valid <= 1'b0;
            o_idx <= {$clog2(CLASS_NUM){1'b0}};
        end
    end

    function [$clog2(CLASS_NUM)-1:0] argmax_func;
       input signed [CLASS_NUM*IN_W-1:0] vals;
       integer i;
       reg signed [IN_W-1:0] max_val;
       reg signed [IN_W-1:0] cur_val;
       reg [CLASS_NUM*IN_W-1:0] tmp;
       begin
           tmp = vals;
           max_val = tmp[IN_W-1:0];
           argmax_func = 0;

           for(i=1; i<CLASS_NUM; i=i+1) begin
               tmp = tmp >> IN_W;
               cur_val = tmp[IN_W-1:0];

               if(cur_val > max_val) begin
                   max_val = cur_val;
                   argmax_func = i[$clog2(CLASS_NUM)-1:0];
               end
           end
       end
   endfunction
endmodule