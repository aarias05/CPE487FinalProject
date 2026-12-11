module star_swarm (
    input  logic        clk_in,
    input  logic        cpu_resetn,

    input  logic        btnc,
    input  logic        btnu,
    input  logic        btnd,
    input  logic        btnl,
    input  logic        btnr,
    input  logic        sw_mute,

    output logic [3:0]  VGA_red,
    output logic [3:0]  VGA_green,
    output logic [3:0]  VGA_blue,
    output logic        VGA_hsync,
    output logic        VGA_vsync,

    output logic [7:0]  SEG7_anode,
    output logic [6:0]  SEG7_seg,

    output logic [15:0] LED,

    output logic        dac_MCLK,
    output logic        dac_LRCK,
    output logic        dac_SCLK,
    output logic        dac_SDIN
);

    localparam int NDIV  = 3;
    localparam int NBOMB = 4;

    logic pxl_clk;

    clk_wiz_0 clk_wiz_inst_0 (
        .clk_in1 (clk_in),
        .clk_out1(pxl_clk)
    );

    logic rst_s0 = 1'b1, rst = 1'b1;
    always_ff @(posedge pxl_clk) begin
        rst_s0 <= ~cpu_resetn;
        rst    <= rst_s0;
    end

    logic [10:0] pixel_row, pixel_col;
    logic [3:0]  r_in, g_in, b_in;
    logic        vsync;
    logic        vsync_d = 1'b1;
    logic        frame_tick;
    logic [9:0]  frame_cnt = '0;

    always_ff @(posedge pxl_clk) begin
        vsync_d <= vsync;
        if (frame_tick) frame_cnt <= frame_cnt + 10'd1;
    end
    assign frame_tick = vsync_d & ~vsync;

    logic b_c, b_u, b_d, b_l, b_r;
    btn_debounce db_c (.clk(pxl_clk), .btn_in(btnc), .btn_out(b_c));
    btn_debounce db_u (.clk(pxl_clk), .btn_in(btnu), .btn_out(b_u));
    btn_debounce db_d (.clk(pxl_clk), .btn_in(btnd), .btn_out(b_d));
    btn_debounce db_l (.clk(pxl_clk), .btn_in(btnl), .btn_out(b_l));
    btn_debounce db_r (.clk(pxl_clk), .btn_in(btnr), .btn_out(b_r));

    logic        playing, ship_dying, new_wave, respawn;
    logic [2:0]  lives;
    logic [3:0]  wave_num;
    logic [23:0] score;
    logic [1:0]  message;

    logic        ship_hit, kill_pulse, wave_clear, missile_hit, diving;
    logic [11:0] kill_points;

    game_fsm fsm (
        .clk        (pxl_clk),
        .rst        (rst),
        .frame_tick (frame_tick),
        .btn_start  (b_c),
        .ship_hit   (ship_hit),
        .kill_pulse (kill_pulse),
        .kill_points(kill_points),
        .wave_clear (wave_clear),
        .playing    (playing),
        .ship_dying (ship_dying),
        .new_wave   (new_wave),
        .respawn    (respawn),
        .lives      (lives),
        .wave_num   (wave_num),
        .score      (score),
        .message    (message)
    );

    logic [10:0] ship_x, ship_y, missile_x, missile_y;
    logic        missile_active, fire_pulse;

    player ply (
        .clk           (pxl_clk),
        .frame_tick    (frame_tick),
        .respawn       (respawn),
        .enable        (playing),
        .btn_l         (b_l),
        .btn_r         (b_r),
        .btn_u         (b_u),
        .btn_d         (b_d),
        .btn_fire      (b_c),
        .missile_hit   (missile_hit),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .missile_active(missile_active),
        .missile_x     (missile_x),
        .missile_y     (missile_y),
        .fire_pulse    (fire_pulse)
    );

    logic [10:0]             swarm_x, swarm_y;
    logic [39:0]             formation;
    logic [NDIV-1:0]         div_active;
    logic [NDIV-1:0][10:0]   div_x, div_y;
    logic [NDIV-1:0][1:0]    div_type;
    logic [NBOMB-1:0]        bomb_active;
    logic [NBOMB-1:0][10:0]  bomb_x, bomb_y;
    logic                    boom_active;
    logic [10:0]             boom_x, boom_y;
    logic [3:0]              boom_timer;

    alien_swarm #(.NDIV(NDIV), .NBOMB(NBOMB)) aliens (
        .clk           (pxl_clk),
        .frame_tick    (frame_tick),
        .new_wave      (new_wave),
        .attack_en     (playing),
        .ship_alive    (playing),
        .wave_num      (wave_num),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .missile_active(missile_active),
        .missile_x     (missile_x),
        .missile_y     (missile_y),
        .swarm_x       (swarm_x),
        .swarm_y       (swarm_y),
        .formation     (formation),
        .div_active    (div_active),
        .div_x         (div_x),
        .div_y         (div_y),
        .div_type      (div_type),
        .bomb_active   (bomb_active),
        .bomb_x        (bomb_x),
        .bomb_y        (bomb_y),
        .boom_active   (boom_active),
        .boom_x        (boom_x),
        .boom_y        (boom_y),
        .boom_timer    (boom_timer),
        .missile_hit   (missile_hit),
        .kill_pulse    (kill_pulse),
        .kill_points   (kill_points),
        .ship_hit      (ship_hit),
        .wave_clear    (wave_clear),
        .diving        (diving)
    );

    logic [2:0] spare_ships;
    assign spare_ships = (lives != 3'd0) ? lives - 3'd1 : 3'd0;

    renderer #(.NDIV(NDIV), .NBOMB(NBOMB)) draw (
        .pixel_row     (pixel_row),
        .pixel_col     (pixel_col),
        .frame_cnt     (frame_cnt),
        .swarm_x       (swarm_x),
        .swarm_y       (swarm_y),
        .formation     (formation),
        .div_active    (div_active),
        .div_x         (div_x),
        .div_y         (div_y),
        .div_type      (div_type),
        .bomb_active   (bomb_active),
        .bomb_x        (bomb_x),
        .bomb_y        (bomb_y),
        .missile_active(missile_active),
        .missile_x     (missile_x),
        .missile_y     (missile_y),
        .ship_visible  (playing || message == 2'd3),
        .ship_exploding(ship_dying),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .boom_active   (boom_active),
        .boom_x        (boom_x),
        .boom_y        (boom_y),
        .boom_timer    (boom_timer),
        .spare_ships   (spare_ships),
        .message       (message),
        .red           (r_in),
        .green         (g_in),
        .blue          (b_in)
    );

    vga_sync vga_driver (
        .pixel_clk(pxl_clk),
        .red_in   (r_in),
        .green_in (g_in),
        .blue_in  (b_in),
        .red_out  (VGA_red),
        .green_out(VGA_green),
        .blue_out (VGA_blue),
        .pixel_row(pixel_row),
        .pixel_col(pixel_col),
        .hsync    (VGA_hsync),
        .vsync    (vsync)
    );
    assign VGA_vsync = vsync;

    score_display seg7 (
        .clk     (pxl_clk),
        .score   (score),
        .wave_num(wave_num),
        .lives   (lives),
        .anode   (SEG7_anode),
        .seg     (SEG7_seg)
    );

    sound_fx sfx (
        .clk       (pxl_clk),
        .frame_tick(frame_tick),
        .mute      (sw_mute),
        .fire_pulse(fire_pulse),
        .kill_pulse(kill_pulse),
        .ship_hit  (ship_hit),
        .diving    (diving && playing),
        .dac_MCLK  (dac_MCLK),
        .dac_LRCK  (dac_LRCK),
        .dac_SCLK  (dac_SCLK),
        .dac_SDIN  (dac_SDIN)
    );

    assign LED[15:11] = {b_u, b_d, b_l, b_r, b_c};
    assign LED[10:3]  = '0;
    assign LED[2:0]   = {lives >= 3'd3, lives >= 3'd2, lives >= 3'd1};

endmodule
