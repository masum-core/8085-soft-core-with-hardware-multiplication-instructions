
`timescale 1ns / 1ps

module mul_unit #(
    parameter USE_MUL = 1   
) (
    // 8-bit multiplier port (for MUL8)
    input  wire [7:0]  a8,
    input  wire [7:0]  b8,
    output wire [15:0] p8,

    // 16-bit multiplier port (for MUL16)
    input  wire [15:0] a16,
    input  wire [15:0] b16,
    output wire [31:0] p16
);

    // Combinational -> single cycle. Nothing sequential here on purpose:
    // that is what makes MUL8/MUL16 "single-cycle" instructions.
    // (With USE_MUL=0 the multipliers are trimmed away by synthesis,
    //  giving you the baseline 8085 area number for comparison.)
    assign p8  = (USE_MUL == 1) ? a8 * b8   : 16'd0;
    assign p16 = (USE_MUL == 1) ? a16 * b16 : 32'd0;

endmodule
