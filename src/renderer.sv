module renderer (
    input  logic [10:0] pixel_row,
    input  logic [10:0] pixel_col,
    input  logic [9:0]  frame_cnt,

    input  logic [10:0] swarm_x,
    input  logic [10:0] swarm_y,
    input  logic [39:0] formation,

    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    input  logic [10:0] ship_x,
    input  logic [10:0] ship_y,

    input  logic        boom_active,
    input  logic [10:0] boom_x,
    input  logic [10:0] boom_y,
    input  logic [3:0]  boom_timer,

    output logic [3:0]  red,
    output logic [3:0]  green,
    output logic [3:0]  blue
);

    logic anim;
    assign anim = frame_cnt[4];

    function automatic logic [1:0] row_type(input logic [2:0] row);
        case (row)
            3'd0:    return 2'd1;
            3'd1:    return 2'd2;
            default: return 2'd3;
        endcase
    endfunction

    function automatic logic [11:0] alien_color(input logic [1:0] t, input logic [3:0] sy);
        case (t)
            2'd1:    return (sy < 4'd10) ? 12'hFD0 : 12'hB80;
            2'd2:    return (sy < 4'd10) ? 12'hA6F : 12'h63B;
            default: return (sy < 4'd10) ? 12'h5F8 : 12'h2A5;
        endcase
    endfunction

    logic        star_on;
    logic [11:0] star_color;
    always_comb begin
        logic [10:0] sy;
        logic [15:0] key;
        logic [31:0] h;
        sy  = pixel_row - {1'b0, frame_cnt};
        key = {sy[9:2], pixel_col[9:2]};
        h   = key * 32'h9E37_79B1;
        star_on = (h[31:25] == 7'd0) && !pixel_col[1] && !sy[1] &&
                  (frame_cnt[6:4] != h[21:19]);
        case (h[24:22])
            3'd0, 3'd1: star_color = 12'hFFF;
            3'd2:       star_color = 12'hFF6;
            3'd3:       star_color = 12'h8CF;
            3'd4:       star_color = 12'hF88;
            default:    star_color = 12'h777;
        endcase
    end

    logic [10:0] f_rx, f_ry;
    logic [2:0]  f_row, f_col;
    logic [3:0]  f_sx, f_sy;
    logic        f_in;
    logic [15:0] f_bits;
    logic        form_on;
    logic [11:0] form_color;

    always_comb begin
        f_rx  = pixel_col - swarm_x;
        f_ry  = pixel_row - swarm_y;
        f_col = f_rx[8:6];
        f_row = f_ry[7:5];
        f_sx  = f_rx[4:1];
        f_sy  = f_ry[4:1];
        f_in  = (f_rx < 11'd512) && (f_rx[5:0] < 6'd32) &&
                (f_ry < 11'd160) && (f_ry[4:0] < 5'd24) &&
                formation[{f_row, f_col}];
    end

    sprite_rom form_rom (
        .id   (3'd1),
        .frame(anim ^ f_col[0]),
        .row  (f_sy),
        .bits (f_bits)
    );

    logic [10:0] tgt_x, tgt_y, g_cx, g_cy;
    logic [1:0]  pup_x, pup_y, ex, ey;
    logic        in_eye, pupil_on, blink;
    logic [7:0]  blink_phase;

    always_comb begin

        tgt_x = missile_active ? missile_x : ship_x + 11'd16;
        tgt_y = missile_active ? missile_y : ship_y;

        g_cx = swarm_x + {2'b00, f_col, 6'd0} + 11'd16;
        g_cy = swarm_y + {3'b000, f_row, 5'd0} + 11'd12;

        if (tgt_x + 11'd40 < g_cx)      pup_x = 2'd0;
        else if (tgt_x > g_cx + 11'd40) pup_x = 2'd2;
        else                            pup_x = 2'd1;
        if (tgt_y + 11'd24 < g_cy)      pup_y = 2'd0;
        else if (tgt_y > g_cy + 11'd24) pup_y = 2'd2;
        else                            pup_y = 2'd1;

        in_eye = (f_sy >= 4'd3) && (f_sy <= 4'd6) &&
                 (((f_sx >= 4'd2)  && (f_sx <= 4'd5)) ||
                  ((f_sx >= 4'd10) && (f_sx <= 4'd13)));
        ex = (f_sx < 4'd8) ? 2'(f_sx - 4'd2) : 2'(f_sx - 4'd10);
        ey = 2'(f_sy - 4'd3);
        pupil_on = ((ex == pup_x) || (ex == pup_x + 2'd1)) &&
                   ((ey == pup_y) || (ey == pup_y + 2'd1));

        blink_phase = frame_cnt[7:0] + {f_row, f_col, 2'b00};
        blink       = (blink_phase[7:3] == 5'd0);
    end

    assign form_on = f_in && (f_bits[4'd15 - f_sx] || in_eye);

    always_comb begin
        if (in_eye && !blink)  form_color = pupil_on ? 12'h113 : 12'hFFF;
        else if (in_eye)       form_color = (ey == 2'd2) ? 12'h113
                                                         : alien_color(row_type(f_row), f_sy);
        else                   form_color = alien_color(row_type(f_row), f_sy);
    end

    logic [10:0] m_rx, m_ry;
    logic        missile_on;
    assign m_rx = pixel_col - missile_x;
    assign m_ry = pixel_row - missile_y;
    assign missile_on = missile_active && (m_rx < 11'd2) && (m_ry < 11'd10);

    logic [10:0] s_rx, s_ry;
    logic [15:0] s_bits;
    logic        ship_on;
    assign s_rx = pixel_col - ship_x;
    assign s_ry = pixel_row - ship_y;

    sprite_rom ship_rom (
        .id   (3'd0),
        .frame(1'b0),
        .row  (s_ry[4:1]),
        .bits (s_bits)
    );

    assign ship_on = (s_rx < 11'd32) && (s_ry < 11'd24) && s_bits[4'd15 - s_rx[4:1]];

    logic [10:0] e_rx, e_ry;
    logic [15:0] e_bits;
    logic        boom_on;
    assign e_rx = pixel_col - boom_x;
    assign e_ry = pixel_row - boom_y;

    sprite_rom boom_rom (
        .id   (3'd4),
        .frame(1'b0),
        .row  (e_ry[4:1]),
        .bits (e_bits)
    );

    assign boom_on = boom_active && (e_rx < 11'd32) && (e_ry < 11'd24) && e_bits[4'd15 - e_rx[4:1]];

    logic [11:0] color;
    always_comb begin
        color = 12'h000;
        if (star_on)    color = star_color;
        if (form_on)    color = form_color;
        if (missile_on) color = 12'hFF4;
        if (ship_on)    color = (s_ry[4:1] < 4'd8) ? 12'hFFF : 12'hF33;
        if (boom_on)    color = (boom_timer > 4'd7) ? 12'hFF4 : 12'hF60;
    end

    assign red   = color[11:8];
    assign green = color[7:4];
    assign blue  = color[3:0];

endmodule
