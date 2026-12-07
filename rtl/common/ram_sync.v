//  同步读ram，存读特征
`include "nn_pkg.vh"

module ram_sync
#(
    parameter DATA_W = `ACT_W,
    parameter ADDR_W = 10,
    parameter DEPTH  = 1 << ADDR_W
)
(
    input wire clk,
    input wire rst_n,

    input wire wr_en,
    input wire [ADDR_W-1:0] wr_addr,
    input wire [DATA_W-1:0] wr_data,

    input wire rd_en,
    input wire [ADDR_W-1:0] rd_addr,
    output reg [DATA_W-1:0] rd_data
);

    reg [DATA_W-1:0] mem [0:DEPTH-1];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_data <= 0;
        end else if (rd_en) begin
            rd_data <= mem[rd_addr];
        end
    end

    always @(posedge clk)begin
        if(wr_en)begin
            mem[wr_addr] <= wr_data;
        end
    end
endmodule