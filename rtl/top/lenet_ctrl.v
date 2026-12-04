//  lenet状态机

`include "lenet_pkg.vh"
`include "nn_pkg.vh"

module lenet_ctrl
#(
    parameter ACT_W = `ACT_W,
    parameter WGT_W = `WGT_W,
    parameter ACC_W = `ACC_W,

    parameter NUM_CLASSES = 10,
    parameter CLASS_W = (NUM_CLASSES <= 1) ? 1 : $clog2(NUM_CLASSES)
)
(
    input wire clk,
    input wire rst_n,
    input wire start,

    output reg busy,
    output reg done,

    output wire i_rd_en,
    // output wire [7:0] i_rd_addr,
    input wire signed [ACT_W-1:0] i_data,

    output wire w_rd_en,
    // output wire [7:0] w_rd_addr,
    input wire signed [WGT_W-1:0] w_data,

    output wire b_rd_en,
    // output wire [7:0] b_rd_addr,
    input wire signed [ACC_W-1:0] b_data,

    output reg [CLASS_W-1:0] class_id
);

    // region 模块reg、wire定义
    // 启动信号
    wire conv1_done;
    wire pool1_done;
    wire conv2_done;
    wire pool2_done;
    wire fc1_done;
    wire fc2_done;
    wire fc3_done;
    wire argmax_done;
    // 结束信号
    wire conv1_done;
    wire pool1_done;
    wire conv2_done;
    wire pool2_done;
    wire fc1_done;
    wire fc2_done;
    wire fc3_done;
    wire argmax_done;
    // endregion 模块reg、wire定义
    // region 例化模块
    // CONV1
    conv_layer #(
        
    )
    conv1(

    );
    // POOL1
    pool2x2 #(
        
    )
    pool1(

    );
    // CONV2
    conv_layer #(

    )
    conv2(

    );
    // POOL2
    pool2x2 #(
        
    )
    pool2(

    );
    // FC1
    fc_layer #(

    )
    fc1(

    );
    // FC2
    fc_layer #(

    )
    fc2(

    );
    // FC3
    fc_layer #(

    )
    fc3(

    );
    // ARGMAX
    argmax #(
        
    )
    argmax(

    );
    // endregion 例化模块
    // region 状态机
    localparam IDLE = 4'd0, CONV1 = 4'd1, POOL1 = 4'd2,
                CONV2 = 4'd3, POOL2 = 4'd4, FC1 = 4'd5, 
                FC2 = 4'd6, FC3 = 4'd7, ARGMAX = 4'd8, DONE = 4'd9;
    reg [3:0] state,next_state;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*)begin
        next_state = state;
        case(state)
            IDLE:begin
                if(start)begin
                    next_state = CONV1;
                end
            end
            CONV1:begin
                if(finish)begin
                    next_state = POOL1;
                end
            end
            POOL1:begin
                if(finish)begin
                    next_state = CONV2;
                end
            end
            CONV2:begin
                if(finish)begin
                    next_state = POOL2;
                end
            end
            POOL2:begin
                if(finish)begin
                    next_state = FC1;
                end
            end
            FC1:begin
                if(finish)begin
                    next_state = FC2;
                end
            end
            FC2:begin
                if(finish)begin
                    next_state = FC3;
                end
            end
            FC3:begin
                if(finish)begin
                    next_state = ARGMAX;
                end
            end
            ARGMAX:begin
                if(finish)begin
                    next_state = DONE;
                end
            end
        endcase
    end            

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
        end
        else begin
            case(state)
                IDLE:begin
                end
                CONV1:begin
                end
                POOL1:begin
                end
                CONV2:begin
                end
                POOL2:begin
                end
                FC1:begin
                end
                FC2:begin
                end
                FC3:begin
                end
                ARGMAX:begin
                end
            endcase
        end
    end
    // endregion 状态机

endmodule