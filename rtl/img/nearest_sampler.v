//    RGB 像素流最近邻采样
//    输入 IN_W x IN_H，输出 OUT_W x OUT_H
//    第一版要求 IN_W/OUT_W、IN_H/OUT_H 为整数
//
//    采样点为每个块的块中心：
//        x_center = (IN_W/OUT_W)/2
//        y_center = (IN_H/OUT_H)/2
//
//    注意：
//      x_cnt   计输入像素，用来判断一行真正结束
//      x_phase 计采样列相位，每 W_STEP 个像素回绕
//      y_phase 计采样行相位，每 H_STEP 行回绕
//      ox/oy   是输出坐标
module nearest_sampler #(
    parameter IN_W  = 640,
    parameter IN_H  = 480,
    parameter OUT_W = 32,
    parameter OUT_H = 32
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        i_pix_valid,
    input  wire [23:0] i_pix_rgb,
    input  wire        i_frame_start,

    output reg         o_valid,
    output reg  [23:0] o_rgb,
    output reg  [9:0]  o_addr,
    output reg         o_frame_done
);

    localparam W_STEP = IN_W / OUT_W;
    localparam H_STEP = IN_H / OUT_H;

    localparam X_CENTER = W_STEP / 2;
    localparam Y_CENTER = H_STEP / 2;

    localparam XCNT_W = (IN_W <= 1) ? 1 : $clog2(IN_W);
    localparam XPH_W  = (W_STEP <= 1) ? 1 : $clog2(W_STEP);
    localparam YPH_W  = (H_STEP <= 1) ? 1 : $clog2(H_STEP);
    localparam OXW    = (OUT_W <= 1) ? 1 : $clog2(OUT_W);
    localparam OYW    = (OUT_H <= 1) ? 1 : $clog2(OUT_H);

    reg [XCNT_W-1:0] x_cnt;
    reg [XPH_W-1:0]  x_phase;
    reg [YPH_W-1:0]  y_phase;
    reg [OXW-1:0]    ox;
    reg [OYW-1:0]    oy;

    localparam IDLE = 2'd0;
    localparam RUN  = 2'd1;
    localparam DONE = 2'd2;

    reg [1:0] state;
    reg [1:0] next_state;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = state;
        case(state)
            IDLE: begin
                if(i_frame_start)
                    next_state = RUN;
            end

            RUN: begin
                // 最后一行采样行结束 -> 整帧采样完成
                if(i_pix_valid &&
                   x_cnt == IN_W - 1 &&
                   y_phase == Y_CENTER &&
                   oy == OUT_H - 1) begin
                    next_state = DONE;
                end
            end

            DONE: begin
                next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            o_valid      <= 1'b0;
            o_rgb        <= 24'd0;
            o_addr       <= 10'd0;
            o_frame_done <= 1'b0;

            x_cnt        <= 0;
            x_phase      <= 0;
            y_phase      <= 0;
            ox           <= 0;
            oy           <= 0;
        end
        else begin
            case(state)
                IDLE: begin
                    o_valid      <= 1'b0;
                    o_frame_done <= 1'b0;

                    if(i_frame_start) begin
                        x_cnt   <= 0;
                        x_phase <= 0;
                        y_phase <= 0;
                        ox      <= 0;
                        oy      <= 0;
                    end
                end

                RUN: begin
                    // 默认不输出，只有命中采样点才拉高
                    o_valid      <= 1'b0;
                    o_frame_done <= 1'b0;

                    if(i_pix_valid) begin

                        // 命中块中心采样点
                        if(x_phase == X_CENTER && y_phase == Y_CENTER) begin
                            o_valid <= 1'b1;
                            o_rgb   <= i_pix_rgb;
                            o_addr  <= oy * OUT_W + ox;
                        end

                        // 输入像素计数
                        if(x_cnt == IN_W - 1) begin
                            // 真正的一行结束
                            x_cnt   <= 0;
                            x_phase <= 0;
                            ox      <= 0;

                            if(y_phase == H_STEP - 1)
                                y_phase <= 0;
                            else
                                y_phase <= y_phase + 1'b1;

                            // 当前行是采样行，输出行号增加
                            if(y_phase == Y_CENTER) begin
                                if(oy != OUT_H - 1)
                                    oy <= oy + 1'b1;
                            end
                        end
                        else begin
                            x_cnt <= x_cnt + 1'b1;

                            if(x_phase == W_STEP - 1)
                                x_phase <= 0;
                            else
                                x_phase <= x_phase + 1'b1;

                            // 采样列之后，输出列号增加
                            if(x_phase == X_CENTER) begin
                                if(ox == OUT_W - 1)
                                    ox <= 0;
                                else
                                    ox <= ox + 1'b1;
                            end
                        end
                    end
                end

                DONE: begin
                    o_valid      <= 1'b0;
                    o_frame_done <= 1'b1;
                end
            endcase
        end
    end
endmodule
