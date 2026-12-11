module alien_swarm (
    input  logic        clk,
    input  logic        frame_tick,
    input  logic        new_wave,

    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    output logic [10:0] swarm_x,
    output logic [10:0] swarm_y,
    output logic [39:0] formation,

    output logic        boom_active,
    output logic [10:0] boom_x,
    output logic [10:0] boom_y,
    output logic [3:0]  boom_timer,

    output logic        missile_hit,
    output logic        kill_pulse,
    output logic [11:0] kill_points,

    output logic        wave_clear
);

    localparam logic [10:0] SWARM_X_MIN   = 11'd32;
    localparam logic [10:0] SWARM_X_MAX   = 11'd288;
    localparam logic [10:0] SWARM_X_START = 11'd160;
    localparam logic [10:0] SWARM_Y       = 11'd64;

    logic [39:0] alive     = '1;
    logic        swarm_dir = 1'b1;
    logic [10:0] sx        = SWARM_X_START;
    logic [10:0] bx = '0, by = '0;
    logic [3:0]  btmr      = '0;
    logic        mhit_q = 1'b0, kill_q = 1'b0;
    logic [11:0] pts_q  = '0;

    assign swarm_x     = sx;
    assign swarm_y     = SWARM_Y;
    assign formation   = alive;
    assign wave_clear  = (alive == 40'd0);
    assign boom_x      = bx;
    assign boom_y      = by;
    assign boom_timer  = btmr;
    assign boom_active = (btmr != 4'd0);
    assign missile_hit = mhit_q;
    assign kill_pulse  = kill_q;
    assign kill_points = pts_q;

    function automatic logic [11:0] points(input logic [2:0] row);
        case (row)
            3'd0:    return 12'h060;
            3'd1:    return 12'h050;
            default: return 12'h030;
        endcase
    endfunction

    logic [10:0] m_rx, m_ry;
    logic [5:0]  m_idx;
    logic        m_hit;
    always_comb begin
        m_rx  = missile_x - sx;
        m_ry  = missile_y - SWARM_Y;
        m_idx = {m_ry[7:5], m_rx[8:6]};
        m_hit = missile_active &&
                (m_rx < 11'd512) && (m_rx[5:0] < 6'd32) &&
                (m_ry < 11'd160) && (m_ry[4:0] < 5'd24) &&
                alive[m_idx];
    end

    always_ff @(posedge clk) begin
        mhit_q <= 1'b0;
        kill_q <= 1'b0;

        if (new_wave) begin
            alive     <= '1;
            sx        <= SWARM_X_START;
            swarm_dir <= 1'b1;
            btmr      <= '0;
        end
        else if (frame_tick) begin

            if (swarm_dir) begin
                if (sx >= SWARM_X_MAX) swarm_dir <= 1'b0;
                else                   sx        <= sx + 11'd1;
            end
            else begin
                if (sx <= SWARM_X_MIN) swarm_dir <= 1'b1;
                else                   sx        <= sx - 11'd1;
            end

            if (btmr != 4'd0) btmr <= btmr - 4'd1;

            if (m_hit) begin
                alive[m_idx] <= 1'b0;
                mhit_q       <= 1'b1;
                kill_q       <= 1'b1;
                pts_q        <= points(m_idx[5:3]);
                bx           <= sx + {2'b00, m_idx[2:0], 6'd0};
                by           <= SWARM_Y + {3'b000, m_idx[5:3], 5'd0};
                btmr         <= 4'd15;
            end
        end
    end

endmodule
