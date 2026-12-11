module font_rom (
    input  logic [1:0] message,
    input  logic [3:0] char_idx,
    input  logic [2:0] row,
    output logic [4:0] bits
);

    logic [3:0] glyph;

    always_comb begin
        glyph = 4'd0;
        case (message)
            2'd1: case (char_idx)
                4'd0: glyph = 4'd10; 4'd1: glyph = 4'd11; 4'd2: glyph = 4'd3;
                4'd3: glyph = 4'd12; 4'd4: glyph = 4'd12; 4'd5: glyph = 4'd0;
                4'd6: glyph = 4'd4;  4'd7: glyph = 4'd6;  4'd8: glyph = 4'd11;
                4'd9: glyph = 4'd3;  default: glyph = 4'd0;
            endcase
            2'd2: case (char_idx)
                4'd1: glyph = 4'd5;  4'd2: glyph = 4'd1;  4'd3: glyph = 4'd8;
                4'd4: glyph = 4'd3;  4'd6: glyph = 4'd9;  4'd7: glyph = 4'd13;
                4'd8: glyph = 4'd3;  4'd9: glyph = 4'd11; default: glyph = 4'd0;
            endcase
            2'd3: case (char_idx)
                4'd0: glyph = 4'd14; 4'd1: glyph = 4'd1;  4'd2: glyph = 4'd13;
                4'd3: glyph = 4'd3;  4'd5: glyph = 4'd2;  4'd6: glyph = 4'd7;
                4'd7: glyph = 4'd3;  4'd8: glyph = 4'd1;  4'd9: glyph = 4'd11;
                default: glyph = 4'd0;
            endcase
            default: glyph = 4'd0;
        endcase
    end

    always_comb begin
        bits = 5'b00000;
        case (glyph)
            4'd1:  case (row) 3'd0: bits=5'b01110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b11111; 3'd4: bits=5'b10001; 3'd5: bits=5'b10001; 3'd6: bits=5'b10001; default: bits=5'b0; endcase
            4'd2:  case (row) 3'd0: bits=5'b01110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10000; 3'd3: bits=5'b10000; 3'd4: bits=5'b10000; 3'd5: bits=5'b10001; 3'd6: bits=5'b01110; default: bits=5'b0; endcase
            4'd3:  case (row) 3'd0: bits=5'b11111; 3'd1: bits=5'b10000; 3'd2: bits=5'b10000; 3'd3: bits=5'b11110; 3'd4: bits=5'b10000; 3'd5: bits=5'b10000; 3'd6: bits=5'b11111; default: bits=5'b0; endcase
            4'd4:  case (row) 3'd0: bits=5'b11111; 3'd1: bits=5'b10000; 3'd2: bits=5'b10000; 3'd3: bits=5'b11110; 3'd4: bits=5'b10000; 3'd5: bits=5'b10000; 3'd6: bits=5'b10000; default: bits=5'b0; endcase
            4'd5:  case (row) 3'd0: bits=5'b01110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10000; 3'd3: bits=5'b10111; 3'd4: bits=5'b10001; 3'd5: bits=5'b10001; 3'd6: bits=5'b01111; default: bits=5'b0; endcase
            4'd6:  case (row) 3'd0: bits=5'b01110; 3'd1: bits=5'b00100; 3'd2: bits=5'b00100; 3'd3: bits=5'b00100; 3'd4: bits=5'b00100; 3'd5: bits=5'b00100; 3'd6: bits=5'b01110; default: bits=5'b0; endcase
            4'd7:  case (row) 3'd0: bits=5'b10000; 3'd1: bits=5'b10000; 3'd2: bits=5'b10000; 3'd3: bits=5'b10000; 3'd4: bits=5'b10000; 3'd5: bits=5'b10000; 3'd6: bits=5'b11111; default: bits=5'b0; endcase
            4'd8:  case (row) 3'd0: bits=5'b10001; 3'd1: bits=5'b11011; 3'd2: bits=5'b10101; 3'd3: bits=5'b10101; 3'd4: bits=5'b10001; 3'd5: bits=5'b10001; 3'd6: bits=5'b10001; default: bits=5'b0; endcase
            4'd9:  case (row) 3'd0: bits=5'b01110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b10001; 3'd4: bits=5'b10001; 3'd5: bits=5'b10001; 3'd6: bits=5'b01110; default: bits=5'b0; endcase
            4'd10: case (row) 3'd0: bits=5'b11110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b11110; 3'd4: bits=5'b10000; 3'd5: bits=5'b10000; 3'd6: bits=5'b10000; default: bits=5'b0; endcase
            4'd11: case (row) 3'd0: bits=5'b11110; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b11110; 3'd4: bits=5'b10100; 3'd5: bits=5'b10010; 3'd6: bits=5'b10001; default: bits=5'b0; endcase
            4'd12: case (row) 3'd0: bits=5'b01111; 3'd1: bits=5'b10000; 3'd2: bits=5'b10000; 3'd3: bits=5'b01110; 3'd4: bits=5'b00001; 3'd5: bits=5'b00001; 3'd6: bits=5'b11110; default: bits=5'b0; endcase
            4'd13: case (row) 3'd0: bits=5'b10001; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b10001; 3'd4: bits=5'b10001; 3'd5: bits=5'b01010; 3'd6: bits=5'b00100; default: bits=5'b0; endcase
            4'd14: case (row) 3'd0: bits=5'b10001; 3'd1: bits=5'b10001; 3'd2: bits=5'b10001; 3'd3: bits=5'b10101; 3'd4: bits=5'b10101; 3'd5: bits=5'b10101; 3'd6: bits=5'b01010; default: bits=5'b0; endcase
            default: bits = 5'b00000;
        endcase
    end

endmodule
