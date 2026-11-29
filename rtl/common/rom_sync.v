//  同步读rom，存读权重偏置
`include "nn_pkg.vh"

module rom_sync
#(
    parameter DATA_W = `WGT_W,
    parameter ADDR_W = 10,
    parameter DEPTH  = 1 << ADDR_W,
    parameter INIT_FILE = ""
)
(
    input wire clk,
    input wire rst_n,

    input wire rd_en,
    input wire [ADDR_W-1:0] rd_addr,
    output reg [DATA_W-1:0] rd_data
);

    reg [DATA_W-1:0] mem [0:DEPTH-1];

    initial begin
        $readmemh(INIT_FILE, mem);
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_data <= 0;
        end else if (rd_en) begin
            rd_data <= mem[rd_addr];
        end
    end
endmodule