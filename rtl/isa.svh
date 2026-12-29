`ifndef ECE447_ISA
`define ECE447_ISA
// One hexadecimal digit identifies the operation.
`define ADD   4'h0
`define SUB   4'h1
`define AND   4'h2
`define OR    4'h3
`define MUL   4'h4
`define SLL   4'h5
`define SRL   4'h6
`define ADDI  4'h7
`define LOAD  4'h8
`define STORE 4'h9
`define BEQ   4'hA
`define JUMP  4'hB
`define FADD  4'hC
`define FMUL  4'hD
`define NOP   4'hE
`define HALT  4'hF
`define BUBBLE 32'hE0000000
`endif
