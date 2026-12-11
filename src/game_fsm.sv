module game_fsm #(
    parameter logic [2:0] START_LIVES  = 3'd3,
    parameter logic [7:0] DYING_FRAMES = 8'd120,
    parameter logic [7:0] CLEAR_FRAMES = 8'd150,
    parameter logic [7:0] OVER_FRAMES  = 8'd60
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        frame_tick,
    input  logic        btn_start,

    input  logic        ship_hit,
    input  logic        kill_pulse,
    input  logic [11:0] kill_points,
    input  logic        wave_clear,

    output logic        playing,
    output logic        ship_dying,
    output logic        new_wave,
    output logic        respawn,
    output logic [2:0]  lives,
    output logic [3:0]  wave_num,
    output logic [23:0] score,
    output logic [1:0]  message
);

    typedef enum logic [2:0] {
        S_ATTRACT, S_PLAYING, S_DYING, S_WAVE_CLEAR, S_GAME_OVER
    } state_t;

    state_t     state = S_ATTRACT;
    logic [7:0] timer = '0;
    logic       start_prev = 1'b0;
    logic       start_edge;

    logic [2:0]  lives_q    = '0;
    logic [3:0]  wave_q     = 4'd1;
    logic [23:0] score_q    = '0;
    logic        new_wave_q = 1'b0;
    logic        respawn_q  = 1'b0;

    assign lives    = lives_q;
    assign wave_num = wave_q;
    assign score    = score_q;
    assign new_wave = new_wave_q;
    assign respawn  = respawn_q;

    assign start_edge = btn_start && !start_prev;

    function automatic logic [23:0] bcd_add(input logic [23:0] a, input logic [11:0] b);
        logic [23:0] bb;
        logic [23:0] r;
        logic [4:0]  d;
        logic        c;
        bb = {12'd0, b};
        c  = 1'b0;
        for (int i = 0; i < 6; i++) begin
            d = {1'b0, a[i*4 +: 4]} + {1'b0, bb[i*4 +: 4]} + {4'd0, c};
            if (d > 5'd9) begin
                d = d + 5'd6;
                c = 1'b1;
            end
            else c = 1'b0;
            r[i*4 +: 4] = d[3:0];
        end
        return r;
    endfunction

    always_ff @(posedge clk) begin
        new_wave_q   <= 1'b0;
        respawn_q    <= 1'b0;
        start_prev <= btn_start;

        if (rst) begin
            state <= S_ATTRACT;
            lives_q <= '0;
            score_q <= '0;
            timer <= '0;
            wave_q <= 4'd1;
            new_wave_q <= 1'b1;
        end
        else begin

            if (kill_pulse) score_q <= bcd_add(score_q, kill_points);

            case (state)
                S_ATTRACT, S_GAME_OVER: begin
                    if (frame_tick && timer != 8'hFF) timer <= timer + 8'd1;
                    if (start_edge && (state == S_ATTRACT || timer >= OVER_FRAMES)) begin
                        score_q    <= '0;
                        lives_q    <= START_LIVES;
                        wave_q <= 4'd1;
                        new_wave_q <= 1'b1;
                        respawn_q  <= 1'b1;
                        state    <= S_PLAYING;
                    end
                end

                S_PLAYING: begin
                    if (ship_hit) begin
                        state <= S_DYING;
                        timer <= '0;
                    end
                    else if (frame_tick && wave_clear) begin
                        state <= S_WAVE_CLEAR;
                        timer <= '0;
                    end
                end

                S_DYING: begin
                    if (frame_tick) begin
                        timer <= timer + 8'd1;
                        if (timer == DYING_FRAMES) begin
                            if (lives_q > 3'd1) begin
                                lives_q   <= lives_q - 3'd1;
                                respawn_q <= 1'b1;
                                state   <= S_PLAYING;
                            end
                            else begin
                                lives_q <= '0;
                                timer <= '0;
                                state <= S_GAME_OVER;
                            end
                        end
                    end
                end

                S_WAVE_CLEAR: begin
                    if (frame_tick) begin
                        timer <= timer + 8'd1;
                        if (timer == CLEAR_FRAMES) begin
                            if (wave_q != 4'd9) wave_q <= wave_q + 4'd1;
                            new_wave_q <= 1'b1;
                            state    <= S_PLAYING;
                        end
                    end
                end

                default: state <= S_ATTRACT;
            endcase
        end
    end

    assign playing    = (state == S_PLAYING);
    assign ship_dying = (state == S_DYING) && (timer < 8'd48);

    always_comb begin
        case (state)
            S_ATTRACT:    message = 2'd1;
            S_GAME_OVER:  message = 2'd2;
            S_WAVE_CLEAR: message = 2'd3;
            default:      message = 2'd0;
        endcase
    end

endmodule
