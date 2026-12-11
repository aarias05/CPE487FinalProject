module player #(
    parameter logic [10:0] X_MIN         = 11'd8,
    parameter logic [10:0] X_MAX         = 11'd760,
    parameter logic [10:0] Y_MIN         = 11'd420,
    parameter logic [10:0] Y_MAX         = 11'd548,
    parameter logic [10:0] X_START       = 11'd384,
    parameter logic [10:0] Y_START       = 11'd540,
    parameter logic [10:0] SPEED_X       = 11'd4,
    parameter logic [10:0] SPEED_Y       = 11'd3,
    parameter logic [10:0] MISSILE_SPEED = 11'd12
) (
    input  logic        clk,
    input  logic        frame_tick,
    input  logic        respawn,
    input  logic        enable,

    input  logic        btn_l,
    input  logic        btn_r,
    input  logic        btn_u,
    input  logic        btn_d,
    input  logic        btn_fire,

    input  logic        missile_hit,

    output logic [10:0] ship_x,
    output logic [10:0] ship_y,
    output logic        missile_active,
    output logic [10:0] missile_x,
    output logic [10:0] missile_y,
    output logic        fire_pulse
);

    logic fire_prev = 1'b0;
    logic fire_req  = 1'b0;

    logic [10:0] sx = X_START, sy = Y_START;
    logic        m_on = 1'b0, fire_q = 1'b0;
    logic [10:0] mx = '0, my = '0;

    assign ship_x         = sx;
    assign ship_y         = sy;
    assign missile_active = m_on;
    assign missile_x      = mx;
    assign missile_y      = my;
    assign fire_pulse     = fire_q;

    always_ff @(posedge clk) begin
        fire_q    <= 1'b0;
        fire_prev <= btn_fire;

        if (respawn) begin
            sx       <= X_START;
            sy       <= Y_START;
            m_on     <= 1'b0;
            fire_req <= 1'b0;
        end
        else if (frame_tick) begin

            if (enable) begin
                if (btn_l && !btn_r) begin
                    if (sx > X_MIN + SPEED_X) sx <= sx - SPEED_X;
                    else                      sx <= X_MIN;
                end
                else if (btn_r && !btn_l) begin
                    if (sx < X_MAX - SPEED_X) sx <= sx + SPEED_X;
                    else                      sx <= X_MAX;
                end

                if (btn_u && !btn_d) begin
                    if (sy > Y_MIN + SPEED_Y) sy <= sy - SPEED_Y;
                    else                      sy <= Y_MIN;
                end
                else if (btn_d && !btn_u) begin
                    if (sy < Y_MAX - SPEED_Y) sy <= sy + SPEED_Y;
                    else                      sy <= Y_MAX;
                end
            end

            if (m_on) begin
                if (my <= MISSILE_SPEED) m_on <= 1'b0;
                else                     my   <= my - MISSILE_SPEED;
            end
            else if (fire_req && enable) begin
                m_on   <= 1'b1;
                mx     <= sx + 11'd15;
                my     <= sy - 11'd6;
                fire_q <= 1'b1;
            end
            fire_req <= 1'b0;
        end

        if (btn_fire && !fire_prev && enable && !respawn) fire_req <= 1'b1;

        if (missile_hit) m_on <= 1'b0;
    end

endmodule
