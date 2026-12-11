module renderer #(
    parameter int NDIV  = 3,
    parameter int NBOMB = 4
) (
    input  logic [10:0] pixel_row,
    input  logic [10:0] pixel_col,
    input  logic [9:0]  frame_cnt,

    input  logic [10:0] swarm_x,
    input  logic [10:0] swarm_y,
    input  logic [39:0] formation,

    input  logic [NDIV-1:0]         div_active,
    input  logic [NDIV-1:0][10:0]   div_x,
    input  logic [NDIV-1:0][10:0]   div_y,
    input  logic [NDIV-1:0][1:0]    div_type,

    input  logic [NBOMB-1:0]        bomb_active,
    input  logic [NBOMB-1:0][10:0]  bomb_x,
    input  logic [NBOMB-1:0][10:0]  bomb_y,

    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    input  logic        ship_visible,
    input  logic        ship_exploding,
    input  logic [10:0] ship_x,
    input  logic [10:0] ship_y,

    input  logic        boom_active,
    input  logic [10:0] boom_x,
    input  logic [10:0] boom_y,
    input  logic [3:0]  boom_timer,

    input  logic [2:0]  spare_ships,
    input  logic [1:0]  message,

    output logic [3:0]  red,
    output logic [3:0]  green,
    output logic [3:0]  blue
);

    localparam logic [11:0] BLACK     = 12'h000;
    localparam logic [11:0] EYE_WHITE = 12'hFFF;
    localparam logic [11:0] PUPIL     = 12'h113;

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

    function automatic logic [1:0] look(input logic [10:0] target, input logic [10:0] centre,
                                        input logic [10:0] margin);
        if (target + margin < centre)      return 2'd0;
        else if (target > centre + margin) return 2'd2;
        else                               return 2'd1;
    endfunction

    function automatic logic [12:0] ghost_pixel(input logic        body_bit,
                                                input logic [3:0]  sx,
                                                input logic [3:0]  sy,
                                                input logic [1:0]  pup_x,
                                                input logic [1:0]  pup_y,
                                                input logic        blink,
                                                input logic [11:0] body);
        logic       in_eye, pupil;
        logic [1:0] ex, ey;
        in_eye = (sy >= 4'd3) && (sy <= 4'd6) &&
                 (((sx >= 4'd2) && (sx <= 4'd5)) || ((sx >= 4'd10) && (sx <= 4'd13)));
        ex     = (sx < 4'd8) ? 2'(sx - 4'd2) : 2'(sx - 4'd10);
        ey     = 2'(sy - 4'd3);
        pupil  = ((ex == pup_x) || (ex == pup_x + 2'd1)) &&
                 ((ey == pup_y) || (ey == pup_y + 2'd1));
        if (in_eye && !blink) return {1'b1, pupil ? PUPIL : EYE_WHITE};
        else if (in_eye)      return {1'b1, (ey == 2'd2) ? PUPIL : body};
        else                  return {body_bit, body};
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

    logic [10:0] ship_cx, ship_cy;
    assign ship_cx = ship_x + 11'd16;
    assign ship_cy = ship_y + 11'd12;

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

    always_comb begin
        logic [10:0] tgt_x, tgt_y, g_cx, g_cy;
        logic [7:0]  blink_phase;
        logic [12:0] px;

        tgt_x = missile_active ? missile_x : ship_cx;
        tgt_y = missile_active ? missile_y : ship_cy;

        g_cx  = swarm_x + {2'b00, f_col, 6'd0} + 11'd16;
        g_cy  = swarm_y + {3'b000, f_row, 5'd0} + 11'd12;

        blink_phase = frame_cnt[7:0] + {f_row, f_col, 2'b00};

        px = ghost_pixel(f_bits[4'd15 - f_sx], f_sx, f_sy,
                         look(tgt_x, g_cx, 11'd40), look(tgt_y, g_cy, 11'd24),
                         blink_phase[7:3] == 5'd0,
                         alien_color(row_type(f_row), f_sy));
        form_on    = f_in && px[12];
        form_color = px[11:0];
    end

    logic [NDIV-1:0] div_on;
    logic [11:0]     div_color [NDIV];

    for (genvar i = 0; i < NDIV; i++) begin : g_div
        logic [10:0] rx, ry;
        logic [15:0] dbits;
        logic [12:0] px;
        assign rx = pixel_col - div_x[i];
        assign ry = pixel_row - div_y[i];

        sprite_rom div_rom (
            .id   (3'd1),
            .frame(frame_cnt[2]),
            .row  (ry[4:1]),
            .bits (dbits)
        );

        assign px = ghost_pixel(dbits[4'd15 - rx[4:1]], rx[4:1], ry[4:1],
                                look(ship_cx, div_x[i] + 11'd16, 11'd40),
                                look(ship_cy, div_y[i] + 11'd12, 11'd24),
                                1'b0, alien_color(div_type[i], ry[4:1]));

        assign div_on[i]    = div_active[i] && (rx < 11'd32) && (ry < 11'd24) && px[12];
        assign div_color[i] = px[11:0];
    end

    logic bomb_on, missile_on;
    always_comb begin
        logic [10:0] rx, ry;
        bomb_on = 1'b0;
        for (int j = 0; j < NBOMB; j++) begin
            rx = pixel_col - bomb_x[j];
            ry = pixel_row - bomb_y[j];
            if (bomb_active[j] && rx < 11'd3 && ry < 11'd8) bomb_on = 1'b1;
        end
        rx = pixel_col - missile_x;
        ry = pixel_row - missile_y;
        missile_on = missile_active && rx < 11'd2 && ry < 11'd10;
    end

    logic [10:0] s_rx, s_ry;
    logic [15:0] s_bits;
    logic        ship_on, ship_boom_on;
    assign s_rx = pixel_col - ship_x;
    assign s_ry = pixel_row - ship_y;

    sprite_rom ship_rom (
        .id   (ship_exploding ? 3'd4 : 3'd0),
        .frame(1'b0),
        .row  (s_ry[4:1]),
        .bits (s_bits)
    );

    assign ship_on      = ship_visible   && (s_rx < 11'd32) && (s_ry < 11'd24) && s_bits[4'd15 - s_rx[4:1]];
    assign ship_boom_on = ship_exploding && (s_rx < 11'd32) && (s_ry < 11'd24) && s_bits[4'd15 - s_rx[4:1]];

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

    logic [10:0] h_rx, h_ry;
    logic [15:0] h_bits;
    logic        hud_ship_on, hud_line_on;
    assign h_rx = pixel_col - 11'd8;
    assign h_ry = pixel_row - 11'd584;

    sprite_rom hud_rom (
        .id   (3'd0),
        .frame(1'b0),
        .row  (h_ry[3:0]),
        .bits (h_bits)
    );

    assign hud_ship_on = (h_rx < 11'd128) && (h_rx[4:0] < 5'd16) && (h_ry < 11'd12) &&
                         ({1'b0, h_rx[6:5]} < spare_ships) && h_bits[4'd15 - h_rx[3:0]];
    assign hud_line_on = (pixel_row == 11'd578) && (pixel_col < 11'd800);

    logic [10:0] t_rx, t_ry;
    logic [4:0]  t_bits;
    logic        text_on;
    assign t_rx = pixel_col - 11'd240;
    assign t_ry = pixel_row - 11'd352;

    font_rom text_rom (
        .message (message),
        .char_idx(t_rx[8:5]),
        .row     (t_ry[4:2]),
        .bits    (t_bits)
    );

    assign text_on = (message != 2'd0) && (t_rx < 11'd320) && (t_ry < 11'd28) &&
                     (t_rx[4:2] < 3'd5) && t_bits[3'd4 - t_rx[4:2]] &&
                     !(message == 2'd1 && frame_cnt[5]);

    logic [11:0] color;
    always_comb begin
        color = BLACK;
        if (star_on)  color = star_color;
        if (form_on)  color = form_color;
        for (int i = 0; i < NDIV; i++)
            if (div_on[i]) color = div_color[i];
        if (bomb_on)      color = frame_cnt[1] ? 12'hFFF : 12'hF44;
        if (missile_on)   color = 12'hFF4;
        if (ship_on)      color = (s_ry[4:1] < 4'd8) ? 12'hFFF : 12'hF33;
        if (ship_boom_on) color = frame_cnt[2] ? 12'hFF0 : 12'hF40;
        if (boom_on)      color = (boom_timer > 4'd7) ? 12'hFF4 : 12'hF60;
        if (hud_line_on)  color = 12'h226;
        if (hud_ship_on)  color = 12'hCCC;
        if (text_on)      color = (message == 2'd2) ? 12'hF22 : 12'hFF0;
    end

    assign red   = color[11:8];
    assign green = color[7:4];
    assign blue  = color[3:0];

endmodule
