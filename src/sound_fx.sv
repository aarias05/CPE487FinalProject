module sound_fx (
    input  logic clk,
    input  logic frame_tick,
    input  logic mute,
    input  logic fire_pulse,
    input  logic kill_pulse,
    input  logic ship_hit,
    input  logic diving,

    output logic dac_MCLK,
    output logic dac_LRCK,
    output logic dac_SCLK,
    output logic dac_SDIN
);

    logic [9:0] tcount = '0;
    logic dac_load_L = 1'b0, dac_load_R = 1'b0;
    logic sample_en;

    always_ff @(posedge clk) begin
        tcount     <= tcount + 10'd1;
        dac_load_L <= (tcount >= 10'h00F) && (tcount < 10'h02E);
        dac_load_R <= (tcount >= 10'h20F) && (tcount < 10'h22E);
    end

    assign dac_MCLK  = ~tcount[1];
    assign dac_LRCK  =  tcount[9];
    assign dac_SCLK  =  tcount[4];
    assign sample_en = (tcount == 10'h100);

    logic [13:0] shot_pitch = '0;
    logic [3:0]  shot_t     = '0;
    logic [4:0]  boom_t     = '0;
    logic [6:0]  death_t    = '0;
    logic [13:0] dive_pitch = 14'd4200;

    always_ff @(posedge clk) begin
        if (fire_pulse) begin
            shot_t     <= 4'd12;
            shot_pitch <= 14'd3400;
        end
        else if (frame_tick && shot_t != 4'd0) begin
            shot_t     <= shot_t - 4'd1;
            shot_pitch <= shot_pitch - 14'd230;
        end

        if (kill_pulse)                           boom_t <= 5'd20;
        else if (frame_tick && boom_t != 5'd0)    boom_t <= boom_t - 5'd1;

        if (ship_hit)                             death_t <= 7'd100;
        else if (frame_tick && death_t != 7'd0)   death_t <= death_t - 7'd1;

        if (frame_tick) begin
            if (!diving || dive_pitch < 14'd1000) dive_pitch <= 14'd4200;
            else                                  dive_pitch <= dive_pitch - 14'd14;
        end
    end

    logic [15:0] shot_phase = '0, dive_phase = '0;
    logic [15:0] noise = 16'h1D2B;
    logic [3:0]  noise_div = '0;
    logic signed [15:0] boom_noise = '0, death_noise = '0;
    logic signed [15:0] data_L = '0;

    function automatic logic signed [15:0] triangle(input logic [15:0] phase);
        logic signed [15:0] idx;
        idx = $signed({2'b00, phase[13:0]});
        case (phase[15:14])
            2'b00:   return idx;
            2'b01:   return 16'sd16383 - idx;
            2'b10:   return -idx;
            default: return idx - 16'sd16383;
        endcase
    endfunction

    always_ff @(posedge clk) begin : synth
        logic signed [19:0] mix;
        logic signed [21:0] scaled_boom, scaled_death;

        if (sample_en) begin
            shot_phase <= shot_phase + {2'b00, shot_pitch};
            dive_phase <= dive_phase + {2'b00, dive_pitch};
            noise      <= {noise[14:0], noise[15] ^ noise[14] ^ noise[12] ^ noise[3]};
            noise_div  <= noise_div + 4'd1;

            if (noise_div[1:0] == 2'b00) boom_noise  <= $signed({noise[15], noise[15], noise[13:0]});
            if (noise_div      == 4'd0)  death_noise <= $signed({noise[15], noise[15], noise[13:0]});

            scaled_boom  = (boom_noise  * $signed({1'b0, boom_t}))  >>> 5;
            scaled_death = (death_noise * $signed({1'b0, death_t})) >>> 7;

            mix = 20'sd0;
            if (shot_t != 4'd0) mix = mix + (triangle(shot_phase) >>> 1);
            if (diving)         mix = mix + (triangle(dive_phase) >>> 3);
            mix = mix + scaled_boom + scaled_death;

            if (mute)                     data_L <= 16'sd0;
            else if (mix >  20'sd32767)   data_L <= 16'sd32767;
            else if (mix < -20'sd32768)   data_L <= -16'sd32768;
            else                          data_L <= mix[15:0];
        end
    end

    dac_if dac (
        .SCLK   (dac_SCLK),
        .L_start(dac_load_L),
        .R_start(dac_load_R),
        .L_data (data_L),
        .R_data (data_L),
        .SDATA  (dac_SDIN)
    );

endmodule
