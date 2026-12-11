module renderer (
    input  logic [10:0] pixel_row,
    input  logic [10:0] pixel_col,
    input  logic [9:0]  frame_cnt,

    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    input  logic [10:0] ship_x,
    input  logic [10:0] ship_y,

    output logic [3:0]  red,
    output logic [3:0]  green,
    output logic [3:0]  blue
);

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

    logic [11:0] color;
    always_comb begin
        color = 12'h000;
        if (star_on)    color = star_color;
        if (missile_on) color = 12'hFF4;
        if (ship_on)    color = (s_ry[4:1] < 4'd8) ? 12'hFFF : 12'hF33;
    end

    assign red   = color[11:8];
    assign green = color[7:4];
    assign blue  = color[3:0];

endmodule
