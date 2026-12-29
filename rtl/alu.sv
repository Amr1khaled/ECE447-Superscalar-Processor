`include "isa.svh"
`timescale 1ns/1ps

// Combinational circuit. Its result changes whenever an input changes.
module alu(input [3:0] op, input [31:0] a, b, output reg [31:0] result);
    always @(*) begin
        case (op)
            `ADD, `ADDI, `LOAD, `STORE: result = a + b;
            `SUB: result = a - b;
            `AND: result = a & b;
            `OR:  result = a | b;
            `MUL: result = a * b;
            `SLL: result = a << b[4:0];
            `SRL: result = a >> b[4:0];
            default: result = 0;
        endcase
    end
endmodule
