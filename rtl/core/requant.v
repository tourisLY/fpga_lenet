//  量化+relu
`include "nn_pkg.vh"

module requant
#(
    parameter IN_W = `ACC_W,
    parameter OUT_W = `ACT_W,
    parameter SHIFT = 8,
    parameter RELU = 1
)
(
    input wire clk,
    input wire rst_n,

    input wire i_valid,
    input wire signed [IN_W-1:0] in_data,

    output reg o_valid,
    output reg signed [OUT_W-1:0] out_data
);

    localparam signed [OUT_W-1:0] max_sat = (1 << (OUT_W-1)) - 1;
    wire signed [IN_W-1:0]q_out;    //四舍五入
    wire signed [OUT_W-1:0]q_sat;   //控制数值范围，避免越界
    wire signed [OUT_W-1:0]q_relu;  //存放relu结果

    assign q_out =  SHIFT > 0?(in_data +(1<<(SHIFT-1))) >>> SHIFT:
                    in_data >>> SHIFT;  // 量化
    assign q_sat = (q_out > max_sat)? max_sat:
                   (q_out < -(max_sat+1))? -(max_sat+1):
                   q_out;  // 饱和
    assign q_relu = RELU?(q_sat < 0)? 0: q_sat:
                    q_sat;  // relu


    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            o_valid <= 0;
            out_data <= 0;
        end
        else if(i_valid)begin
            o_valid <= 1;
            out_data <= q_relu;
        end
        else begin
            o_valid <= 0;
        end
    end

endmodule