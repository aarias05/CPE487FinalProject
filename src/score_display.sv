module score_display (
    input  logic        clk,
    input  logic [23:0] score,
    input  logic [3:0]  wave_num,
    input  logic [2:0]  lives,

    output logic [7:0]  anode,
    output logic [6:0]  seg
);

    logic [16:0] refresh = '0;
    logic [2:0]  dig;
    logic [3:0]  data4;
    logic        blank;
    logic [5:0]  lead_zero;

    always_ff @(posedge clk) refresh <= refresh + 17'd1;
    assign dig = refresh[16:14];

    always_comb begin
        lead_zero[5] = (score[23:20] == 4'd0);
        for (int k = 4; k >= 0; k--)
            lead_zero[k] = lead_zero[k+1] && (score[k*4 +: 4] == 4'd0);
    end

    always_comb begin
        blank = 1'b0;
        case (dig)
            3'd7:    data4 = {1'b0, lives};
            3'd6:    data4 = wave_num;
            3'd0:    data4 = score[3:0];
            default: begin
                data4 = score[dig*4 +: 4];
                blank = lead_zero[dig];
            end
        endcase
    end

    always_comb begin
        if (blank) seg = 7'b1111111;
        else case (data4)
            4'h0: seg = 7'b0000001;
            4'h1: seg = 7'b1001111;
            4'h2: seg = 7'b0010010;
            4'h3: seg = 7'b0000110;
            4'h4: seg = 7'b1001100;
            4'h5: seg = 7'b0100100;
            4'h6: seg = 7'b0100000;
            4'h7: seg = 7'b0001111;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0000100;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b1100000;
            4'hC: seg = 7'b0110001;
            4'hD: seg = 7'b1000010;
            4'hE: seg = 7'b0110000;
            4'hF: seg = 7'b0111000;
            default: seg = 7'b1111111;
        endcase
    end

    always_comb begin
        anode = 8'hFF;
        anode[dig] = 1'b0;
    end

endmodule
