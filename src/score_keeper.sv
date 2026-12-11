module score_keeper #(
    parameter logic [7:0] CLEAR_FRAMES = 8'd120
) (
    input  logic        clk,
    input  logic        rst,
    input  logic        frame_tick,
    input  logic        kill_pulse,
    input  logic [11:0] kill_points,
    input  logic        wave_clear,

    output logic [23:0] score,
    output logic [3:0]  wave_num,
    output logic        new_wave
);

    logic [23:0] score_q = '0;
    logic [3:0]  wave_q  = 4'd1;
    logic        nw_q    = 1'b0;
    logic [7:0]  timer   = '0;

    assign score    = score_q;
    assign wave_num = wave_q;
    assign new_wave = nw_q;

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
        nw_q <= 1'b0;

        if (rst) begin
            score_q <= '0;
            wave_q  <= 4'd1;
            timer   <= '0;
            nw_q    <= 1'b1;
        end
        else begin
            if (kill_pulse) score_q <= bcd_add(score_q, kill_points);

            if (frame_tick) begin
                if (wave_clear) begin
                    timer <= timer + 8'd1;
                    if (timer == CLEAR_FRAMES) begin
                        timer <= '0;
                        nw_q  <= 1'b1;
                        if (wave_q != 4'd9) wave_q <= wave_q + 4'd1;
                    end
                end
                else timer <= '0;
            end
        end
    end

endmodule
