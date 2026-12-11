module btn_debounce #(
    parameter int CNT_BITS = 19
) (
    input  logic clk,
    input  logic btn_in,
    output logic btn_out
);

    logic                s0 = 1'b0, s1 = 1'b0;
    logic                state = 1'b0;
    logic [CNT_BITS-1:0] cnt = '0;

    always_ff @(posedge clk) begin
        s0 <= btn_in;
        s1 <= s0;

        if (s1 == state) begin
            cnt <= '0;
        end
        else begin
            cnt <= cnt + 1'b1;
            if (&cnt) state <= s1;
        end
    end

    assign btn_out = state;

endmodule
