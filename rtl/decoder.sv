`include "isa.svh"
`timescale 1ns/1ps

// Start here. The decoder splits one instruction into five fields.
module decoder(
    input  [31:0] instruction,
    output [3:0]  op,
    output [4:0]  rd, rs, rt,
    output [31:0] immediate,
    output        uses_rs, uses_rt
);
    assign op = instruction[31:28]; // Which operation?
    // A fifth bit on each INTERNAL register index selects the FP bank.
    // LOAD bit 16 selects an FP destination. STORE bit 24 selects FP data.
    wire fp = op == `FADD || op == `FMUL;
    assign rd = {fp || (op == `LOAD && instruction[16]), instruction[27:24]};
    assign rs = {fp, instruction[23:20]};  // memory base is always an integer
    assign rt = {fp || (op == `STORE && instruction[24]), instruction[19:16]};
    assign immediate = {{16{instruction[15]}}, instruction[15:0]};
    assign uses_rs = fp || (op <= `BEQ);
    assign uses_rt = fp || (op <= `SRL) || (op == `STORE) || (op == `BEQ);
endmodule
