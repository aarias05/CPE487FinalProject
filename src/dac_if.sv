module dac_if (
    input  logic               SCLK,
    input  logic               L_start,
    input  logic               R_start,

    input  logic signed [15:0] L_data,
    input  logic signed [15:0] R_data,

    output logic               SDATA
);

    logic [15:0] sreg;

    always_ff @(negedge SCLK) begin
        if (L_start)
            sreg <= L_data;
        else if (R_start)
            sreg <= R_data;
        else
            sreg <= {sreg[14:0], 1'b0};
    end

    assign SDATA = sreg[15];

endmodule
