module sprite_rom (
    input  logic [2:0]  id,
    input  logic        frame,
    input  logic [3:0]  row,
    output logic [15:0] bits
);

    always_comb begin
        bits = 16'h0000;
        if (id == 3'd0) begin
            case (row)
                4'd0:  bits = 16'b0000000110000000;
                4'd1:  bits = 16'b0000000110000000;
                4'd2:  bits = 16'b0000001111000000;
                4'd3:  bits = 16'b0000001111000000;
                4'd4:  bits = 16'b0000011111100000;
                4'd5:  bits = 16'b0100011001100010;
                4'd6:  bits = 16'b0100111111110010;
                4'd7:  bits = 16'b0101111111111010;
                4'd8:  bits = 16'b0111111111111110;
                4'd9:  bits = 16'b0111110110111110;
                4'd10: bits = 16'b0110000110000110;
                4'd11: bits = 16'b0100000000000010;
                default: bits = 16'h0000;
            endcase
        end
    end

endmodule
