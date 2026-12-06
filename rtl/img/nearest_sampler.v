//    输入 RGB 像素流
//    根据 x/y 计数器选 32×32 个像素
//    输出被选中的 RGB + 目标地址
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

    localparam w_step = IN_W >> 5;
    localparam h_step = IN_H >> 5;
    localparam w_step_half = w_step >> 1;
    localparam h_step_half = h_step >> 1;

    localparam IDLE = 2'd0, RUN = 2'd1, DONE = 2'd2;
    reg [1:0] state, next_state;

    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            state <= IDLE;
        end
        else begin
            state <= next_state;
        end
    end

    always @(*)begin
        case(state)
            IDLE: begin
                if(i_frame_start) next_state = RUN;
                else next_state = IDLE;
            end
            RUN: begin
                if(o_addr == 10'd1023) next_state = DONE;
                else next_state = RUN;
            end
            DONE: begin
                next_state = IDLE;
            end
            default: next_state = IDLE;
        endcase
    end
    reg [9:0] x_cnt, y_cnt;
    reg [9:0] x_temp, y_temp;
    always @(posedge clk or negedge rst_n)begin
        if(!rst_n)begin
            o_valid <= 1'b0;
            o_rgb <= 24'd0;
            o_addr <= 10'd0;
            o_frame_done <= 1'b0;
            x_cnt <= 10'd0;
            y_cnt <= 10'd0;
            x_temp <= 10'd0;
            y_temp <= 10'd0;
        end
        else begin
            case(state)
                IDLE:begin
                    o_valid <= 1'b0;
                    o_frame_done <= 1'b0;
                    x_cnt <= 10'd0;
                    y_cnt <= 10'd0;
                    o_addr <= 10'd0;
                    x_temp <= 10'd0;
                    y_temp <= 10'd0;
                    if(i_frame_start)begin
                        x_temp <= w_step;
                        y_temp <= h_step;
                    end
                end
                RUN:begin
                    if(i_pix_valid)begin
                        if(x_temp == w_step_half + w_step)begin
                            x_temp <= w_step_half;
                            if(y_temp == h_step_half + h_step)begin
                                y_temp <= h_step_half;
                            end
                            else begin
                                y_temp <= y_temp + 1;
                            end
                        end
                        else begin
                            x_temp <= x_temp + 1;
                        end
                    end

                    //todo 处理像素数据
                end
                DONE:begin
                end
            endcase
        end
    end
 endmodule