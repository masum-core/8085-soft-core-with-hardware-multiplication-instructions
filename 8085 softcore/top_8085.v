
`timescale 1ns / 1ps

module top_8085 (
    input  wire clk,
    input  wire reset,      // synchronous, active high
    output wire halted      // goes high when the CPU executes HLT
);

    wire [15:0] mem_addr;
    wire [7:0]  mem_din;
    wire        mem_rd;

    cpu_8085 u_cpu (
        .clk      (clk),
        .reset    (reset),
        .mem_addr (mem_addr),
        .mem_din  (mem_din),
        .mem_rd   (mem_rd),
        .halted   (halted)
    );

    memory u_mem (
        .addr (mem_addr),
        .rd   (mem_rd),
        .dout (mem_din),
        .din  (8'h00),
        .wr   (1'b0),
        .clk  (clk)
    );

endmodule
