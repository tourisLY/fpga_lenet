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

    output reg i_rd_en,
    output reg [16:0] i_rd_addr,
    input wire signed [ACT_W-1:0] i_data,

    output reg w_rd_en,
    output reg [16:0] w_rd_addr,
    input wire signed [WGT_W-1:0] w_data,

    output reg b_rd_en,
    output reg [16:0] b_rd_addr,
    input wire signed [ACC_W-1:0] b_data,

    output reg o_wr_en,
    output reg [16:0] o_wr_addr,
    output reg signed [ACT_W-1:0] o_data,

    output reg [CLASS_W-1:0] class_id,

    output reg [3:0] layer_sel
);

    // region 模块reg、wire定义
    // 启动信号
    reg conv1_start;
    reg pool1_start;
    reg conv2_start;
    reg pool2_start;
    reg fc1_start;
    reg fc2_start;
    reg fc3_start;
    reg argmax_start;
    // 结束信号
    wire conv1_done;
    wire pool1_done;
    wire conv2_done;
    wire pool2_done;
    wire fc1_done;
    wire fc2_done;
    wire fc3_done;
    wire argmax_done;
    // 忙信号
    wire conv1_busy;
    wire pool1_busy;
    wire conv2_busy;
    wire pool2_busy;
    wire fc1_busy;
    wire fc2_busy;
    wire fc3_busy;
    // 地址使能
    wire conv1_i_rd_en, conv1_w_rd_en, conv1_b_rd_en;
    wire pool1_i_rd_en, pool1_w_rd_en, pool1_b_rd_en;
    wire conv2_i_rd_en, conv2_w_rd_en, conv2_b_rd_en;
    wire pool2_i_rd_en, pool2_w_rd_en, pool2_b_rd_en;
    wire fc1_i_rd_en, fc1_w_rd_en, fc1_b_rd_en;
    wire fc2_i_rd_en, fc2_w_rd_en, fc2_b_rd_en;
    wire fc3_i_rd_en, fc3_w_rd_en, fc3_b_rd_en;
    // 输出使能
    wire conv1_o_wr_en;
    wire pool1_o_wr_en;
    wire conv2_o_wr_en;
    wire pool2_o_wr_en;
    wire fc1_o_wr_en;
    wire fc2_o_wr_en;
    wire fc3_o_wr_en;
    // 设定地址宽度
    localparam CONV1_IAW = $clog2(`CONV1_IC * `CONV1_IH * `CONV1_IW);
    localparam CONV1_WAW = $clog2(`CONV1_W_NUM);
    localparam CONV1_BAW = $clog2(`CONV1_B_NUM);
    localparam CONV1_OAW = $clog2(`CONV1_OC * `CONV1_OH * `CONV1_OW);

    localparam POOL1_IAW = $clog2(`POOL1_C * `POOL1_IH * `POOL1_IW);
    localparam POOL1_OAW = $clog2(`POOL1_C * `POOL1_OH * `POOL1_OW);

    localparam CONV2_IAW = $clog2(`CONV2_IC * `CONV2_IH * `CONV2_IW);
    localparam CONV2_WAW = $clog2(`CONV2_W_NUM);
    localparam CONV2_BAW = $clog2(`CONV2_B_NUM);
    localparam CONV2_OAW = $clog2(`CONV2_OC * `CONV2_OH * `CONV2_OW);    

    localparam POOL2_IAW = $clog2(`POOL2_C * `POOL2_IH * `POOL2_IW);
    localparam POOL2_OAW = $clog2(`POOL2_C * `POOL2_OH * `POOL2_OW);

    localparam FC1_IAW = $clog2(`FC1_IN);
    localparam FC1_WAW = $clog2(`FC1_W_NUM);
    localparam FC1_BAW = $clog2(`FC1_B_NUM);
    localparam FC1_OAW = $clog2(`FC1_OUT);

    localparam FC2_IAW = $clog2(`FC2_IN);
    localparam FC2_WAW = $clog2(`FC2_W_NUM);
    localparam FC2_BAW = $clog2(`FC2_B_NUM);
    localparam FC2_OAW = $clog2(`FC2_OUT);

    localparam FC3_IAW = $clog2(`FC3_IN);
    localparam FC3_WAW = $clog2(`FC3_W_NUM);
    localparam FC3_BAW = $clog2(`FC3_B_NUM);
    localparam FC3_OAW = $clog2(`FC3_OUT);



    localparam ARGMAX_IAW = NUM_CLASSES * ACT_W;
    
    // 定义数据
    wire signed [ACT_W-1:0] conv1_i_data;
    wire signed [WGT_W-1:0] conv1_w_data;
    wire signed [ACC_W-1:0] conv1_b_data;
    wire signed [ACT_W-1:0] conv1_o_data;

    wire signed [ACT_W-1:0] pool1_i_data;
    wire signed [ACT_W-1:0] pool1_o_data;

    wire signed [ACT_W-1:0] conv2_i_data;
    wire signed [WGT_W-1:0] conv2_w_data;
    wire signed [ACC_W-1:0] conv2_b_data;
    wire signed [ACT_W-1:0] conv2_o_data;

    wire signed [ACT_W-1:0] pool2_i_data;
    wire signed [ACT_W-1:0] pool2_o_data;

    wire signed [ACT_W-1:0] fc1_i_data;
    wire signed [WGT_W-1:0] fc1_w_data;
    wire signed [ACC_W-1:0] fc1_b_data;
    wire signed [ACT_W-1:0] fc1_o_data;

    wire signed [ACT_W-1:0] fc2_i_data;
    wire signed [WGT_W-1:0] fc2_w_data;
    wire signed [ACC_W-1:0] fc2_b_data;
    wire signed [ACT_W-1:0] fc2_o_data;

    wire signed [ACT_W-1:0] fc3_i_data;
    wire signed [WGT_W-1:0] fc3_w_data;
    wire signed [ACC_W-1:0] fc3_b_data;
    wire signed [ACT_W-1:0] fc3_o_data;

    reg signed [ARGMAX_IAW-1:0] argmax_i_data;
    wire [CLASS_W-1:0] argmax_idx;

    // 设定地址
    wire [CONV1_IAW-1:0] conv1_i_addr;
    wire [CONV1_WAW-1:0] conv1_w_addr;
    wire [CONV1_BAW-1:0] conv1_b_addr;
    wire [CONV1_OAW-1:0] conv1_o_addr;

    wire [POOL1_IAW-1:0] pool1_i_addr;
    wire [POOL1_OAW-1:0] pool1_o_addr;

    wire [CONV2_IAW-1:0] conv2_i_addr;
    wire [CONV2_WAW-1:0] conv2_w_addr;
    wire [CONV2_BAW-1:0] conv2_b_addr;
    wire [CONV2_OAW-1:0] conv2_o_addr;

    wire [POOL2_IAW-1:0] pool2_i_addr;
    wire [POOL2_OAW-1:0] pool2_o_addr;

    wire [FC1_IAW-1:0] fc1_i_addr;
    wire [FC1_WAW-1:0] fc1_w_addr;
    wire [FC1_BAW-1:0] fc1_b_addr;
    wire [FC1_OAW-1:0] fc1_o_addr;

    wire [FC2_IAW-1:0] fc2_i_addr;
    wire [FC2_WAW-1:0] fc2_w_addr;
    wire [FC2_BAW-1:0] fc2_b_addr;
    wire [FC2_OAW-1:0] fc2_o_addr;

    wire [FC3_IAW-1:0] fc3_i_addr;
    wire [FC3_WAW-1:0] fc3_w_addr;
    wire [FC3_BAW-1:0] fc3_b_addr;
    wire [FC3_OAW-1:0] fc3_o_addr; 
    // 数据广播
    assign conv1_i_data = i_data;
    assign conv1_w_data = w_data;
    assign conv1_b_data = b_data;
    assign pool1_i_data = conv1_i_data;
    assign conv2_i_data = pool1_i_data;
    assign conv2_w_data = w_data;
    assign conv2_b_data = b_data;
    assign pool2_i_data = conv2_i_data;
    assign fc1_i_data = pool2_i_data;
    assign fc1_w_data = w_data;
    assign fc1_b_data = b_data;
    assign fc2_i_data = fc1_i_data;
    assign fc2_w_data = w_data;
    assign fc2_b_data = b_data;
    assign fc3_i_data = fc2_i_data;
    assign fc3_w_data = w_data;
    assign fc3_b_data = b_data;

    // endregion 模块reg、wire定义

    reg signed [ACT_W-1:0] logits [0:NUM_CLASSES-1];
    // region 例化模块
    // CONV1
    conv_layer #(
        .IC(`CONV1_IC),
        .OC(`CONV1_OC),
        .K(`CONV1_K),
        .H(`CONV1_IH),
        .W(`CONV1_IW),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .SHIFT(8),
        .RELU(1)
    )
    conv1(
        .clk(clk),
        .rst_n(rst_n),
        .start(conv1_start),
        .done(conv1_done),
        .busy(conv1_busy),
        .i_rd_en(conv1_i_rd_en),
        .i_rd_addr(conv1_i_addr),
        .i_data(conv1_i_data),
        .w_rd_en(conv1_w_rd_en),
        .w_rd_addr(conv1_w_addr),
        .w_data(conv1_w_data),
        .b_rd_en(conv1_b_rd_en),
        .b_rd_addr(conv1_b_addr),
        .b_data(conv1_b_data),
        .o_wr_en(conv1_o_wr_en),
        .o_wr_addr(conv1_o_addr),
        .o_data(conv1_o_data)
    );
    // POOL1
    pool2x2 #(
        .IW(`POOL1_IW),
        .IH(`POOL1_IH),
        .C(`POOL1_C),
        .OW(`POOL1_OW),
        .OH(`POOL1_OH)
    )
    pool1(
        .clk(clk),
        .rst_n(rst_n),
        .start(pool1_start),
        .done(pool1_done),
        .busy(pool1_busy),
        .i_rd_en(pool1_i_rd_en),
        .i_rd_addr(pool1_i_addr),
        .i_data(pool1_i_data),
        .o_wr_en(pool1_o_wr_en),
        .o_wr_addr(pool1_o_addr),
        .o_data(pool1_o_data)
    );
    // CONV2
    conv_layer #(
        .IC(`CONV2_IC),
        .OC(`CONV2_OC),
        .K(`CONV2_K),
        .H(`CONV2_IH),
        .W(`CONV2_IW),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .SHIFT(8),
        .RELU(1)
    )
    conv2(
        .clk(clk),
        .rst_n(rst_n),
        .start(conv2_start),
        .done(conv2_done),  
        .busy(conv2_busy),
        .i_rd_en(conv2_i_rd_en),
        .i_rd_addr(conv2_i_addr),
        .i_data(conv2_i_data),
        .w_rd_en(conv2_w_rd_en),
        .w_rd_addr(conv2_w_addr),
        .w_data(conv2_w_data),
        .b_rd_en(conv2_b_rd_en),
        .b_rd_addr(conv2_b_addr),
        .b_data(conv2_b_data),
        .o_wr_en(conv2_o_wr_en),
        .o_wr_addr(conv2_o_addr),
        .o_data(conv2_o_data)
    );
    // POOL2
    pool2x2 #(
        .IW(`POOL2_IW),
        .IH(`POOL2_IH),
        .C(`POOL2_C),
        .OW(`POOL2_OW),
        .OH(`POOL2_OH)
    )
    pool2(
        .clk(clk),
        .rst_n(rst_n),
        .start(pool2_start),
        .done(pool2_done),
        .busy(pool2_busy),
        .i_rd_en(pool2_i_rd_en),
        .i_rd_addr(pool2_i_addr),
        .i_data(pool2_i_data),
        .o_wr_en(pool2_o_wr_en),
        .o_wr_addr(pool2_o_addr),
        .o_data(pool2_o_data)
    );
    // FC1
    fc_layer #(
        .IN_N(`FC1_IN),
        .OUT_N(`FC1_OUT),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .SHIFT(8),
        .RELU(1)
    )
    fc1(
        .clk(clk),
        .rst_n(rst_n),
        .start(fc1_start),
        .done(fc1_done),
        .busy(fc1_busy),
        .x_en(fc1_i_rd_en),
        .x_addr(fc1_i_addr),
        .x_data(fc1_i_data),
        .w_en(fc1_w_rd_en),
        .w_addr(fc1_w_addr),
        .w_data(fc1_w_data),
        .b_en(fc1_b_rd_en),
        .b_addr(fc1_b_addr),
        .b_data(fc1_b_data),
        .o_wr_en(fc1_o_wr_en),
        .o_wr_addr(fc1_o_addr),
        .o_wr_data(fc1_o_data)
    );
    // FC2
    fc_layer #(
        .IN_N(`FC2_IN),    
        .OUT_N(`FC2_OUT),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .SHIFT(8),
        .RELU(1)
    )
    fc2(
        .clk(clk),
        .rst_n(rst_n),
        .start(fc2_start),
        .done(fc2_done),
        .busy(fc2_busy),
        .x_en(fc2_i_rd_en),
        .x_addr(fc2_i_addr),
        .x_data(fc2_i_data),
        .w_en(fc2_w_rd_en),
        .w_addr(fc2_w_addr),
        .w_data(fc2_w_data),
        .b_en(fc2_b_rd_en),
        .b_addr(fc2_b_addr),
        .b_data(fc2_b_data),
        .o_wr_en(fc2_o_wr_en),
        .o_wr_addr(fc2_o_addr),
        .o_wr_data(fc2_o_data)
    );
    // FC3
    fc_layer #(
        .IN_N(`FC3_IN),    
        .OUT_N(`FC3_OUT),
        .ACT_W(ACT_W),
        .WGT_W(WGT_W),
        .ACC_W(ACC_W),
        .SHIFT(8),
        .RELU(0)
    )
    fc3(
        .clk(clk),
        .rst_n(rst_n),
        .start(fc3_start),
        .done(fc3_done),
        .busy(fc3_busy),
        .x_en(fc3_i_rd_en),
        .x_addr(fc3_i_addr),
        .x_data(fc3_i_data),
        .w_en(fc3_w_rd_en),
        .w_addr(fc3_w_addr),
        .w_data(fc3_w_data),
        .b_en(fc3_b_rd_en),
        .b_addr(fc3_b_addr),
        .b_data(fc3_b_data),
        .o_wr_en(fc3_o_wr_en),
        .o_wr_addr(fc3_o_addr),
        .o_wr_data(fc3_o_data)
    );
    // ARGMAX
    argmax #(
        .IN_W(ACT_W),
        .CLASS_NUM(NUM_CLASSES)
    )
    u_argmax(
        .clk(clk),
        .rst_n(rst_n),
        .i_valid(argmax_start),
        .i_vals(argmax_i_data),
        .o_valid(argmax_done),
        .o_idx(argmax_idx)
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
                if(conv1_done)begin
                    next_state = POOL1;
                end
            end
            POOL1:begin
                if(pool1_done)begin
                    next_state = CONV2;
                end
            end
            CONV2:begin
                if(conv2_done)begin
                    next_state = POOL2;
                end
            end
            POOL2:begin
                if(pool2_done)begin
                    next_state = FC1;
                end
            end
            FC1:begin
                if(fc1_done)begin
                    next_state = FC2;
                end
            end
            FC2:begin
                if(fc2_done)begin
                    next_state = FC3;
                end
            end
            FC3:begin
                if(fc3_done)begin
                    next_state = ARGMAX;
                end
            end
            ARGMAX:begin
                if(argmax_done)begin
                    next_state = DONE;
                end
            end
            DONE:begin
                next_state = IDLE;
            end
        endcase
    end            

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n)begin
            busy <= 0;
            done <= 0;
            conv1_start <= 0;
            pool1_start <= 0;
            conv2_start <= 0;
            pool2_start <= 0;
            fc1_start <= 0;
            fc2_start <= 0;
            fc3_start <= 0;
            argmax_start <= 0;
        end
        else begin
            case(state)
                IDLE:begin
                    done <= 0;
                    busy <= 0;
                    if(start)begin
                        busy <= 1;
                        done <= 0;
                    end
                end
                CONV1:begin
                    conv1_start <= 1;
                    if(conv1_busy || conv1_done)begin
                        conv1_start <= 0;
                    end
                end
                POOL1:begin
                    pool1_start <= 1;
                    if(pool1_busy || pool1_done)begin
                        pool1_start <= 0;
                    end
                end
                CONV2:begin
                    conv2_start <= 1;
                    if(conv2_busy || conv2_done)begin
                        conv2_start <= 0;
                    end
                end
                POOL2:begin
                    pool2_start <= 1;
                    if(pool2_busy || pool2_done)begin
                        pool2_start <= 0;
                    end
                end
                FC1:begin
                    fc1_start <= 1;
                    if(fc1_busy || fc1_done)begin
                        fc1_start <= 0;
                    end
                end
                FC2:begin
                    fc2_start <= 1;
                    if(fc2_busy || fc2_done)begin
                        fc2_start <= 0;
                    end
                end
                FC3:begin
                    fc3_start <= 1;
                    if(fc3_busy || fc3_done)begin
                        fc3_start <= 0;
                    end
                    if(fc3_o_wr_en)
                        logits[fc3_o_addr] <= fc3_o_data;
                end
                ARGMAX:begin
                    argmax_start <= 1;
                    argmax_i_data <= {
                        logits[9], logits[8], logits[7], logits[6], logits[5],
                        logits[4], logits[3], logits[2], logits[1], logits[0]
                    };
                    if(argmax_done)begin
                        argmax_start <= 0;
                        class_id <= argmax_idx;
                    end
                end
                DONE:begin
                    done <= 1;
                    busy <= 0;
                end
            endcase
        end
    end
    always @(*)begin
        case(state)
            IDLE:layer_sel = 4'd0;
            CONV1:layer_sel = 4'd1;
            POOL1:layer_sel = 4'd2;
            CONV2:layer_sel = 4'd3;
            POOL2:layer_sel = 4'd4;
            FC1:layer_sel = 4'd5;
            FC2:layer_sel = 4'd6;
            FC3:layer_sel = 4'd7;
            ARGMAX:layer_sel = 4'd8;
            DONE:layer_sel = 4'd9;
            default:layer_sel = 4'd0;
        endcase
    end
    // endregion 状态机
    // region 地址赋值
    always @(*)begin
        case(state)
            IDLE:begin
                i_rd_addr = 0;
                w_rd_addr = 0;
                b_rd_addr = 0;
                o_wr_addr = 0;
            end
            CONV1:begin
                i_rd_addr = conv1_i_addr;
                w_rd_addr = conv1_w_addr;
                b_rd_addr = conv1_b_addr;
                o_wr_addr = conv1_o_addr;
            end
            POOL1:begin
                i_rd_addr = pool1_i_addr;
                w_rd_addr = 0;
                b_rd_addr = 0;
                o_wr_addr = pool1_o_addr;
            end
            CONV2:begin
                i_rd_addr = conv2_i_addr;
                w_rd_addr = conv2_w_addr;
                b_rd_addr = conv2_b_addr;
                o_wr_addr = conv2_o_addr;
            end
            POOL2:begin
                i_rd_addr = pool2_i_addr;
                w_rd_addr = 0;
                b_rd_addr = 0;
                o_wr_addr = pool2_o_addr;
            end
            FC1:begin
                i_rd_addr = fc1_i_addr;
                w_rd_addr = fc1_w_addr;
                b_rd_addr = fc1_b_addr;
                o_wr_addr = fc1_o_addr;
            end
            FC2:begin
                i_rd_addr = fc2_i_addr;
                w_rd_addr = fc2_w_addr;
                b_rd_addr = fc2_b_addr;
                o_wr_addr = fc2_o_addr;
            end
            FC3:begin
                i_rd_addr = fc3_i_addr;
                w_rd_addr = fc3_w_addr;
                b_rd_addr = fc3_b_addr;
                o_wr_addr = fc3_o_addr;
            end 
            ARGMAX:begin
                i_rd_addr = 0;
                w_rd_addr = 0;
                b_rd_addr = 0;
                o_wr_addr = 0;
            end
            DONE:begin
                i_rd_addr = 0;
                w_rd_addr = 0;
                b_rd_addr = 0;
                o_wr_addr = 0;
            end
        endcase
    end
    // endregion
    // region 数据赋值
    always @(*)begin
        case(state)
            IDLE:begin
                o_data = 0;
            end
            CONV1:begin
                o_data = conv1_o_data;
            end
            POOL1:begin
                o_data = pool1_o_data;
            end
            CONV2:begin
                o_data = conv2_o_data;
            end
            POOL2:begin
                o_data = pool2_o_data;
            end
            FC1:begin
                o_data = fc1_o_data;
            end
            FC2:begin
                o_data = fc2_o_data;
            end
            FC3:begin
                o_data = fc3_o_data;
            end 
            ARGMAX:begin
                o_data = 0;
            end
            DONE:begin
                o_data = 0;
            end
        endcase
    end
    // endregion
    // region 信号驱动

    always @(*)begin
        case(state)
            IDLE:begin
                i_rd_en = 0;
                w_rd_en = 0;
                b_rd_en = 0;
                o_wr_en = 0;
            end
            CONV1:begin
                i_rd_en = conv1_i_rd_en;
                w_rd_en = conv1_w_rd_en;
                b_rd_en = conv1_b_rd_en;
                o_wr_en = conv1_o_wr_en;
            end
            POOL1:begin
                i_rd_en = pool1_i_rd_en;
                w_rd_en = 0;
                b_rd_en = 0;
                o_wr_en = pool1_o_wr_en;
            end
            CONV2:begin
                i_rd_en = conv2_i_rd_en;
                w_rd_en = conv2_w_rd_en;
                b_rd_en = conv2_b_rd_en;
                o_wr_en = conv2_o_wr_en;
            end
            POOL2:begin
                i_rd_en = pool2_i_rd_en;
                w_rd_en = 0;
                b_rd_en = 0;
                o_wr_en = pool2_o_wr_en;
            end
            FC1:begin
                i_rd_en = fc1_i_rd_en;
                w_rd_en = fc1_w_rd_en;
                b_rd_en = fc1_b_rd_en;
                o_wr_en = fc1_o_wr_en;
            end
            FC2:begin
                i_rd_en = fc2_i_rd_en;
                w_rd_en = fc2_w_rd_en;
                b_rd_en = fc2_b_rd_en;
                o_wr_en = fc2_o_wr_en;
            end
            FC3:begin
                i_rd_en = fc3_i_rd_en;
                w_rd_en = fc3_w_rd_en;
                b_rd_en = fc3_b_rd_en;
                o_wr_en = fc3_o_wr_en;
            end
            ARGMAX:begin
                i_rd_en = 0;
                w_rd_en = 0;
                b_rd_en = 0;
                o_wr_en = 0;
            end
            DONE:begin
                i_rd_en = 0;
                w_rd_en = 0;
                b_rd_en = 0;
                o_wr_en = 0;
            end
        endcase
    end

    // endregion 信号驱动
endmodule