
`timescale 1ns / 1ps

module memory (
    input  wire [15:0] addr,
    input  wire        rd,          // read 
    output wire [7:0]  dout,
    input  wire [7:0]  din,        
    input  wire        wr,         
    input  wire        clk
);

    reg [7:0] mem [0:4095];
    integer i;

    initial begin
        for (i = 0; i < 4096; i = i + 1)
            mem[i] = 8'h00;

 
        // Until then every location reads 00h, which is NOP.
    end

    // combinational read: like a fast ROM / SRAM with zero wait states
    assign dout = mem[addr[11:0]];

endmodule
