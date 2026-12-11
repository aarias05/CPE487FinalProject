module alien_swarm #(
    parameter int NDIV  = 3,
    parameter int NBOMB = 4
) (
    input  logic        clk,
    input  logic        frame_tick,
    input  logic        new_wave,
    input  logic        attack_en,
    input  logic        ship_alive,
    input  logic [3:0]  wave_num,

    input  logic [10:0] ship_x,
    input  logic [10:0] ship_y,
    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    output logic [10:0] swarm_x,
    output logic [10:0] swarm_y,
    output logic [39:0] formation,

    output logic [NDIV-1:0]         div_active,
    output logic [NDIV-1:0][10:0]   div_x,
    output logic [NDIV-1:0][10:0]   div_y,
    output logic [NDIV-1:0][1:0]    div_type,

    output logic [NBOMB-1:0]        bomb_active,
    output logic [NBOMB-1:0][10:0]  bomb_x,
    output logic [NBOMB-1:0][10:0]  bomb_y,

    output logic        boom_active,
    output logic [10:0] boom_x,
    output logic [10:0] boom_y,
    output logic [3:0]  boom_timer,

    output logic        missile_hit,
    output logic        kill_pulse,
    output logic [11:0] kill_points,
    output logic        ship_hit,

    output logic        wave_clear,
    output logic        diving
);

    localparam logic [10:0] SWARM_X_MIN   = 11'd32;
    localparam logic [10:0] SWARM_X_MAX   = 11'd288;
    localparam logic [10:0] SWARM_X_START = 11'd160;
    localparam logic [10:0] SWARM_Y       = 11'd64;
    localparam logic [10:0] SCREEN_H      = 11'd600;
    localparam logic [10:0] DIVER_X_MAX   = 11'd768;
    localparam logic [10:0] BOMB_SPEED    = 11'd5;

    localparam logic [1:0] D_FREE = 2'd0, D_PEEL = 2'd1, D_DIVE = 2'd2, D_RETURN = 2'd3;

    logic [39:0] alive        = '1;
    logic        swarm_dir    = 1'b1;
    logic [7:0]  launch_timer = 8'd120;
    logic [15:0] lfsr         = 16'hACE1;

    logic [1:0]        d_state [NDIV];
    logic [2:0]        d_row   [NDIV];
    logic [2:0]        d_col   [NDIV];
    logic [10:0]       d_x     [NDIV];
    logic [10:0]       d_y     [NDIV];
    logic signed [4:0] d_vx    [NDIV];
    logic [5:0]        d_t     [NDIV];
    logic [5:0]        d_cd    [NDIV];

    logic [10:0] b_x [NBOMB];
    logic [10:0] b_y [NBOMB];
    logic [NBOMB-1:0] b_on = '0;

    assign swarm_y = SWARM_Y;

    function automatic logic [1:0] row_type(input logic [2:0] row);
        case (row)
            3'd0:    return 2'd1;
            3'd1:    return 2'd2;
            default: return 2'd3;
        endcase
    endfunction

    function automatic logic [11:0] points(input logic [2:0] row, input logic in_air);
        case (row_type(row))
            2'd1:    return in_air ? 12'h150 : 12'h060;
            2'd2:    return in_air ? 12'h100 : 12'h050;
            default: return in_air ? 12'h060 : 12'h030;
        endcase
    endfunction

    logic [39:0] busy;
    always_comb begin
        busy = '0;
        for (int i = 0; i < NDIV; i++)
            if (d_state[i] != D_FREE) busy[{d_row[i], d_col[i]}] = 1'b1;
    end
    assign formation  = alive & ~busy;
    assign wave_clear = (alive == 40'd0);

    logic [10:0] m_rx, m_ry;
    logic [5:0]  m_idx;
    logic        m_form_hit;
    always_comb begin
        m_rx  = missile_x - swarm_x;
        m_ry  = missile_y - swarm_y;
        m_idx = {m_ry[7:5], m_rx[8:6]};
        m_form_hit = missile_active &&
                     (m_rx < 11'd512) && (m_rx[5:0] < 6'd32) &&
                     (m_ry < 11'd160) && (m_ry[4:0] < 5'd24) &&
                     formation[m_idx];
    end

    logic [NDIV-1:0] m_div_hit, d_ship_hit;
    always_comb begin
        logic [10:0] rx, ry;
        for (int i = 0; i < NDIV; i++) begin

            rx = missile_x - d_x[i];
            ry = missile_y - d_y[i];
            m_div_hit[i] = missile_active && (d_state[i] != D_FREE) &&
                           (rx < 11'd32) && (ry < 11'd24);

            rx = d_x[i] - ship_x + 11'd24;
            ry = d_y[i] - ship_y + 11'd18;
            d_ship_hit[i] = ship_alive && (d_state[i] != D_FREE) &&
                            (rx < 11'd48) && (ry < 11'd36);
        end
    end

    logic [NBOMB-1:0] b_ship_hit;
    always_comb begin
        logic [10:0] rx, ry;
        for (int j = 0; j < NBOMB; j++) begin
            rx = b_x[j] - ship_x;
            ry = b_y[j] + 11'd8 - ship_y;
            b_ship_hit[j] = ship_alive && b_on[j] &&
                            (rx >= 11'd5) && (rx < 11'd27) &&
                            (ry >= 11'd4) && (ry < 11'd24);
        end
    end

    always_ff @(posedge clk) begin : update
        logic              hit_done;
        logic              bomb_done;
        logic              launched;
        logic [2:0]        r, c;
        logic [10:0]       slot_x, slot_y;
        logic signed [11:0] nx, dxs, step;
        logic [2:0]        max_div;
        logic [2:0]        vy;
        logic [7:0]        reload;

        lfsr <= {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};

        missile_hit <= 1'b0;
        kill_pulse  <= 1'b0;
        ship_hit    <= 1'b0;

        if (new_wave) begin
            alive        <= '1;
            swarm_x      <= SWARM_X_START;
            swarm_dir    <= 1'b1;
            b_on         <= '0;
            boom_timer   <= '0;
            launch_timer <= 8'd120;
            for (int i = 0; i < NDIV; i++) d_state[i] <= D_FREE;
        end
        else if (frame_tick) begin

            max_div = (wave_num >= 4'd3) ? 3'(NDIV) : 3'd2;
            vy      = 3'd3 + ((wave_num >= 4'd3) ? 3'd1 : 3'd0) + ((wave_num >= 4'd6) ? 3'd1 : 3'd0);
            reload  = (wave_num >= 4'd9) ? 8'd28 : (8'd100 - {1'b0, wave_num, 3'b000});

            if (swarm_dir) begin
                if (swarm_x >= SWARM_X_MAX) swarm_dir <= 1'b0;
                else                        swarm_x   <= swarm_x + 11'd1;
            end
            else begin
                if (swarm_x <= SWARM_X_MIN) swarm_dir <= 1'b1;
                else                        swarm_x   <= swarm_x - 11'd1;
            end

            if (boom_timer != 4'd0) boom_timer <= boom_timer - 4'd1;

            for (int i = 0; i < NDIV; i++) begin
                slot_x = swarm_x + {2'b00, d_col[i], 6'd0};
                slot_y = swarm_y + {3'b000, d_row[i], 5'd0};
                if (d_cd[i] != 6'd0) d_cd[i] <= d_cd[i] - 6'd1;

                case (d_state[i])
                    D_PEEL: begin

                        d_t[i] <= d_t[i] + 6'd1;
                        if (d_t[i] < 6'd10) d_y[i] <= d_y[i] - 11'd2;
                        else                d_y[i] <= d_y[i] + 11'd2;
                        if (d_col[i] < 3'd4) d_x[i] <= (d_x[i] > 11'd2) ? d_x[i] - 11'd2 : 11'd0;
                        else                 d_x[i] <= (d_x[i] < DIVER_X_MAX - 11'd2) ? d_x[i] + 11'd2 : DIVER_X_MAX;
                        if (d_t[i] == 6'd19) begin
                            d_state[i] <= D_DIVE;
                            d_t[i]     <= '0;
                            d_vx[i]    <= (d_col[i] < 3'd4) ? -5'sd2 : 5'sd2;
                        end
                    end

                    D_DIVE: begin
                        d_t[i] <= d_t[i] + 6'd1;
                        d_y[i] <= d_y[i] + {8'd0, vy};

                        if (d_t[i][1:0] == 2'b00 && d_y[i] < ship_y) begin
                            if ((d_x[i] + 11'd4 < ship_x) && d_vx[i] < 5'sd4)
                                d_vx[i] <= d_vx[i] + 5'sd1;
                            else if ((d_x[i] > ship_x + 11'd4) && d_vx[i] > -5'sd4)
                                d_vx[i] <= d_vx[i] - 5'sd1;
                        end
                        nx = $signed({1'b0, d_x[i]}) + 12'(d_vx[i]);
                        if (nx < 0)                                d_x[i] <= 11'd0;
                        else if (nx > $signed({1'b0, DIVER_X_MAX})) d_x[i] <= DIVER_X_MAX;
                        else                                       d_x[i] <= nx[10:0];

                        if (d_y[i] >= SCREEN_H && d_y[i] < 11'd1024) begin
                            d_state[i] <= D_RETURN;
                            d_y[i]     <= 11'd2024;
                        end
                    end

                    D_RETURN: begin

                        if (d_y[i] >= 11'd1024 || d_y[i] + 11'd2 < slot_y) d_y[i] <= d_y[i] + 11'd2;
                        else                                              d_y[i] <= slot_y;

                        dxs  = $signed({1'b0, slot_x}) - $signed({1'b0, d_x[i]});
                        step = dxs >>> 3;
                        if (step == 0) step = (dxs > 0) ? 12'sd1 : (dxs < 0) ? -12'sd1 : 12'sd0;
                        d_x[i] <= d_x[i] + step[10:0];
                        if (d_y[i] == slot_y && dxs <= 12'sd2 && dxs >= -12'sd2)
                            d_state[i] <= D_FREE;
                    end

                    default: ;
                endcase
            end

            for (int j = 0; j < NBOMB; j++) begin
                if (b_on[j]) begin
                    if (b_y[j] >= SCREEN_H - BOMB_SPEED) b_on[j] <= 1'b0;
                    else                                 b_y[j]  <= b_y[j] + BOMB_SPEED;
                end
            end

            bomb_done = 1'b0;
            for (int i = 0; i < NDIV; i++) begin
                if (!bomb_done && attack_en && d_state[i] == D_DIVE && d_cd[i] == 6'd0 &&
                    d_y[i] > 11'd150 && d_y[i] < 11'd400 && lfsr[2:0] == 3'(i)) begin
                    for (int j = 0; j < NBOMB; j++) begin
                        if (!bomb_done && !b_on[j]) begin
                            b_on[j]   <= 1'b1;
                            b_x[j]    <= d_x[i] + 11'd15;
                            b_y[j]    <= d_y[i] + 11'd24;
                            d_cd[i]   <= 6'd24;
                            bomb_done = 1'b1;
                        end
                    end
                end
            end

            if (attack_en && launch_timer != 8'd0) launch_timer <= launch_timer - 8'd1;

            launched = 1'b0;
            r = lfsr[10:8];
            c = lfsr[13:11];
            if (attack_en && ship_alive && launch_timer == 8'd0 && r < 3'd5 && formation[{r, c}]) begin
                for (int i = 0; i < NDIV; i++) begin
                    if (!launched && i < max_div && d_state[i] == D_FREE) begin
                        d_state[i] <= D_PEEL;
                        d_row[i]   <= r;
                        d_col[i]   <= c;
                        d_x[i]     <= swarm_x + {2'b00, c, 6'd0};
                        d_y[i]     <= swarm_y + {3'b000, r, 5'd0};
                        d_t[i]     <= '0;
                        d_vx[i]    <= '0;
                        d_cd[i]    <= 6'd20;
                        launched   = 1'b1;
                    end
                end
                if (launched) launch_timer <= reload;
            end

            hit_done = 1'b0;

            for (int i = 0; i < NDIV; i++) begin
                if (!hit_done && m_div_hit[i]) begin
                    alive[{d_row[i], d_col[i]}] <= 1'b0;
                    d_state[i]  <= D_FREE;
                    missile_hit <= 1'b1;
                    kill_pulse  <= 1'b1;
                    kill_points <= points(d_row[i], 1'b1);
                    boom_x      <= d_x[i];
                    boom_y      <= d_y[i];
                    boom_timer  <= 4'd15;
                    hit_done    = 1'b1;
                end
            end

            if (!hit_done && m_form_hit) begin
                alive[m_idx] <= 1'b0;
                missile_hit  <= 1'b1;
                kill_pulse   <= 1'b1;
                kill_points  <= points(m_idx[5:3], 1'b0);
                boom_x       <= swarm_x + {2'b00, m_idx[2:0], 6'd0};
                boom_y       <= swarm_y + {3'b000, m_idx[5:3], 5'd0};
                boom_timer   <= 4'd15;
                hit_done     = 1'b1;
            end

            for (int i = 0; i < NDIV; i++) begin
                if (d_ship_hit[i]) begin
                    alive[{d_row[i], d_col[i]}] <= 1'b0;
                    d_state[i] <= D_FREE;
                    ship_hit   <= 1'b1;
                end
            end

            for (int j = 0; j < NBOMB; j++) begin
                if (b_ship_hit[j]) begin
                    b_on[j]  <= 1'b0;
                    ship_hit <= 1'b1;
                end
            end
        end
    end

    always_comb begin
        for (int i = 0; i < NDIV; i++) begin
            div_active[i] = (d_state[i] != D_FREE);
            div_x[i]      = d_x[i];
            div_y[i]      = d_y[i];
            div_type[i]   = row_type(d_row[i]);
        end
        for (int j = 0; j < NBOMB; j++) begin
            bomb_active[j] = b_on[j];
            bomb_x[j]      = b_x[j];
            bomb_y[j]      = b_y[j];
        end
    end

    assign boom_active = (boom_timer != 4'd0);
    assign diving      = |div_active;

endmodule
