`include "isa.svh"
`timescale 1ns/1ps

// Two read ports, one write port. R0..R15 occupy 0..15 and F0..F15 occupy 16..31.
module register_file(
    input clk, reset, input [4:0] rs, rt, input write_enable,
    input [4:0] rd, input [31:0] data, output [31:0] read_a, read_b
);
    reg [31:0] regs [0:31];
    integer i;
    wire write_ok = write_enable && rd != 0;
    always @(posedge clk) begin
        if (reset) begin
            for (i=0; i<32; i=i+1) regs[i] <= 0;
        end else if (write_ok) regs[rd] <= data;
    end
    // A simultaneous WB and ID access to the same register sees the new value.
    assign read_a = (write_ok && rd == rs) ? data : regs[rs];
    assign read_b = (write_ok && rd == rt) ? data : regs[rt];
endmodule
