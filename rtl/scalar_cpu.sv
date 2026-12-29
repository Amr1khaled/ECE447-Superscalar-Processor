`include "isa.svh"
`timescale 1ns/1ps

// Single-issue five-stage core. The testbench supplies the two memories.
// d, x, m, w identify the instruction in ID, EX, MEM and WB respectively.
// MUL and FADD hold EX for 3 cycles and FMUL for 4, as in the dual core, so
// that speedup compares equal operation latencies. EX is not pipelined here.
module scalar_cpu(
    input clk, reset,
    input unit_latency,  // 1: every operation spends one cycle in EX
    input [31:0] instruction, mem_read_data,
    output reg [31:0] pc, output [31:0] mem_address, mem_write_data,
    output mem_write, stall, redirect, output reg halted
);

    reg [31:0] d_insn, d_pc;
    reg [3:0] x_op;
    reg [4:0] x_rd, x_rs, x_rt;
    reg [31:0] x_a, x_b, x_imm, x_pc;
    reg [3:0] m_op, w_op;
    reg [4:0] m_rd, w_rd;
    reg [31:0] m_result, m_store, w_data;


    // ID. Let decode see a value being written on this very clock edge.
    wire [3:0] d_op;
    wire [4:0] d_rd, d_rs, d_rt;
    wire [31:0] d_imm;
    wire reads_a, reads_b;
    decoder decode(d_insn, d_op, d_rd, d_rs, d_rt, d_imm, reads_a, reads_b);
    wire w_writes = (w_op <= `LOAD || w_op == `FADD || w_op == `FMUL)
                    && (w_rd != 0) && !halted;
    wire [31:0] d_a, d_b;
    register_file rf(clk, reset, d_rs, d_rt, w_writes, w_rd, w_data, d_a, d_b);

    // EX. An arithmetic result can bypass MEM. Loads need a cycle in memory.
    wire m_forwards = (m_op <= `ADDI || m_op == `FADD || m_op == `FMUL)
                      && (m_rd != 0);
    wire [31:0] a, b;
    hazard_unit hazards(
        .is_load(x_op == `LOAD), .x_rd(x_rd), .d_rs(d_rs), .d_rt(d_rt),
        .reads_a(reads_a), .reads_b(reads_b), .stall(stall),
        .x_rs(x_rs), .x_rt(x_rt), .x_a(x_a), .x_b(x_b),
        .m_forwards(m_forwards), .m_rd(m_rd), .m_result(m_result),
        .w_writes(w_writes), .w_rd(w_rd), .w_data(w_data), .a(a), .b(b)
    );
    wire use_imm = x_op == `ADDI || x_op == `LOAD || x_op == `STORE;
    wire [31:0] int_answer, fp_answer;
    wire [31:0] answer = (x_op == `FADD || x_op == `FMUL) ? fp_answer : int_answer;
    fp_alu fp_execute(x_op == `FMUL, a, b, fp_answer);
    alu execute(x_op, a, use_imm ? x_imm : b, int_answer);
    assign redirect = (x_op == `BEQ && a == b) || x_op == `JUMP;
    wire [31:0] target = x_pc + 1 + x_imm;

    // Valid bits tell a NOP of the program from a bubble. Only counters use them.
    reg d_valid, x_valid, m_valid, w_valid;

    // Multi-cycle EX. x_left counts the extra cycles still needed.
    reg [1:0] x_left;
    wire x_busy = x_left != 0;
    function [1:0] extra;
        input [3:0] code;
        case (code)
            `FMUL: extra = 3;
            `MUL, `FADD: extra = 2;
            default: extra = 0;
        endcase
    endfunction

    // MEM. A store uses b as its data and the ALU result as its address.
    assign mem_address = m_result;
    assign mem_write_data = m_store;
    assign mem_write = !reset && !halted && (m_op == `STORE);

    // At each rising edge, all five stages advance together. Nonblocking
    // assignments (<=) make each stage read the previous stage's old values.
    always @(posedge clk) begin
        if (reset) begin
            pc <= 0;
            halted <= 0;
            d_insn <= `BUBBLE;
            d_pc <= 0;
            x_op <= `NOP; x_rd <= 0; x_rs <= 0; x_rt <= 0;
            x_a <= 0; x_b <= 0; x_pc <= 0; x_imm <= 0;
            m_op <= `NOP; m_rd <= 0; m_result <= 0; m_store <= 0;
            w_op <= `NOP; w_rd <= 0; w_data <= 0; x_left <= 0;
            d_valid <= 0; x_valid <= 0; m_valid <= 0; w_valid <= 0;
        end else if (!halted) begin
            // WB
            // The register file handles writes at the same edge.
            if (w_op == `HALT) halted <= 1;

            // MEM -> WB
            w_op <= m_op;
            w_valid <= m_valid;
            w_rd <= m_rd;
            w_data <= (m_op == `LOAD) ? mem_read_data : m_result;

            if (x_busy) begin
                // Hold IF, ID and EX. Send a bubble to MEM. Keep the forwarded
                // operands, because their producers are leaving the pipeline.
                x_left <= x_left - 1;
                x_a <= a; x_b <= b;
                m_op <= `NOP;
                m_valid <= 0;
            end else begin
                // EX -> MEM
                m_op <= x_op;
                m_valid <= x_valid;
                m_rd <= x_rd;
                m_result <= answer;
                m_store <= b;

                x_left <= (redirect || stall || x_op == `HALT || unit_latency) ? 2'd0
                                                                           : extra(d_op);
                // ID -> EX. Replacing the operation with NOP cancels side effects.
                x_op <= (redirect || stall || x_op == `HALT) ? `NOP : d_op;
                x_valid <= d_valid && !(redirect || stall || x_op == `HALT);
                x_rd <= d_rd; x_rs <= d_rs; x_rt <= d_rt;
                x_a <= d_a; x_b <= d_b; x_imm <= d_imm; x_pc <= d_pc;

                // IF -> ID. Predict the next sequential instruction. A taken
                // branch discards both younger instructions. HALT drains the pipe.
                if (redirect) begin
                    pc <= target;
                    d_insn <= `BUBBLE; d_valid <= 0;
                end else if (x_op == `HALT || m_op == `HALT || w_op == `HALT) begin
                    d_insn <= `BUBBLE; d_valid <= 0;
                end else if (!stall) begin
                    d_insn <= instruction; d_valid <= 1;
                    d_pc <= pc;
                    pc <= pc + 1;
                end
            end
        end
    end
endmodule
