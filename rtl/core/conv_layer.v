//  整层卷积

`include "nn_pkg.vh"

module conv_layer #(
    parameter IC = 1, // 输入通道数
    parameter OC = 1, // 输出通道数
    parameter K = 3,  // 卷积核大小
    parameter H = 32, // 输入特征图高度
    parameter W = 32, // 输入特征图宽度

    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter OH = H - K + 1, // 输出特征图高度
    parameter OW = W - K + 1, // 输出特征图宽度

    parameter ICW = (IC <= 1) ? 1 : $clog2(IC),
    parameter KW  = (K  <= 1) ? 1 : $clog2(K),
    parameter OCW = (OC <= 1) ? 1 : $clog2(OC),
    parameter OHW = (OH <= 1) ? 1 : $clog2(OH),
    parameter OWW = (OW <= 1) ? 1 : $clog2(OW),

    parameter IAW = (IC*H*W <= 1) ? 1 : $clog2(IC*H*W), // 输入地址宽度
    parameter WAW = (OC*IC*K*K <= 1) ? 1 : $clog2(OC*IC*K*K), // 权重地址宽度
    parameter BAW = (OC <= 1) ? 1 : $clog2(OC), // 偏置地址宽度
    parameter OAW = (OC*OH*OW <= 1) ? 1 : $clog2(OC*OH*OW),// 输出地址宽度

    parameter SHIFT = 8,
    parameter RELU = 1
)(
    input wire clk,
    input wire rst_n,
    input wire start,

    output reg busy,
    output reg done,
    
    output wire i_rd_en,
    output wire [IAW-1:0] i_rd_addr,
    input wire signed [ACT_W-1:0] i_data,
    
    output wire w_rd_en,
    output wire [WAW-1:0] w_rd_addr,
    input wire signed [WGT_W-1:0] w_data,
    
    output wire b_rd_en,
    output wire [BAW-1:0] b_rd_addr,
    input wire signed [ACC_W-1:0] b_data,
    
    output reg o_wr_en,
    output reg [OAW-1:0] o_wr_addr,
    output reg signed [ACT_W-1:0] o_data
);

    wire conv_busy, conv_done;
    wire signed [ACT_W-1:0] conv_o_q;

    reg conv_start;

    conv_core #(
        .IC(IC),
        .OC(OC),
        .IH(H),
        .IW(W),
        .K(K),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .IAW(IAW),
        .WAW(WAW),
        .BAW(BAW),
        .SHIFT(SHIFT),
        .RELU(RELU)
    ) conv_core_inst (
        .clk(clk),
        .rst_n(rst_n),
        .start(conv_start),

        .oc(oc),
        .oh(oh),
        .ow(ow),

        .busy(conv_busy),
        .done(conv_done),

        .i_rd_en(i_rd_en),
        .i_rd_addr(i_rd_addr),
        .i_data(i_data),

        .w_rd_en(w_rd_en),
        .w_rd_addr(w_rd_addr),
        .w_data(w_data),

        .b_rd_en(b_rd_en),
        .b_rd_addr(b_rd_addr),
        .b_data(b_data),

        .o_q(conv_o_q)
    );

    localparam IDLE = 2'b00, DONE = 2'b01, WAIT = 2'b10, CONV = 2'b11;
    reg [1:0] state, next_state;

    reg [OCW-1:0] oc;
    reg [OHW-1:0] oh;
    reg [OWW-1:0] ow;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    always @(*) begin
        case(state)
            IDLE: begin
                if(start) next_state = CONV;
                else next_state = IDLE;
            end
            CONV: begin
                if(!conv_busy) next_state = WAIT;
                else next_state = CONV;
            end
            WAIT: begin
                if(oc == OC-1 && oh == OH-1 && ow == OW-1 && conv_done) next_state = DONE;
                else if(conv_done) next_state = CONV;
                else next_state = WAIT;
            end
            DONE: begin
                next_state = IDLE;
            end
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            busy <= 0;
            done <= 0;
            o_wr_en <= 0;
            o_wr_addr <= 0;
            o_data <= 0;
            oc <= 0;
            oh <= 0;
            ow <= 0;
            conv_start <= 0;
        end else begin
            case(state)
                IDLE: begin
                    busy <= 0;
                    done <= 0;
                    o_wr_en <= 0;
                    o_wr_addr <= 0;
                    o_data <= 0;
                    if(start)begin
                        busy <= 1;
                        done <= 0;
                        o_wr_en <= 0;
                        o_wr_addr <= 0;
                        o_data <= 0;
                        oc <= 0;
                        oh <= 0;
                        ow <= 0;
                    end
                end
                CONV: begin
                    o_wr_en <= 0;
                    if(!conv_busy) begin
                        conv_start <= 1;
                    end
                end
                WAIT: begin
                    conv_start <= 0;
                    o_wr_en <= 0;
                    if(conv_done)begin
                        o_wr_en <= 1;
                        o_wr_addr <= oc*OH*OW + oh*OW + ow;
                        o_data <= conv_o_q;
                        if(ow == OW-1)begin
                            ow <= 0;
                            if(oh == OH-1)begin
                                oh <= 0;
                                if(oc == OC-1)begin
                                    oc <= 0;
                                end else begin
                                    oc <= oc + 1;
                                end
                            end else begin
                                oh <= oh + 1;
                            end
                        end else begin
                            ow <= ow + 1;
                        end
                    end
                end
                DONE: begin
                    busy <= 0;
                    done <= 1;
                    o_wr_en <= 0;
                    o_wr_addr <= 0;
                    o_data <= 0;
                end
            endcase
        end
    end
endmodule