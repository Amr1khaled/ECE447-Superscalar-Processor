`include "isa.svh"
`timescale 1ns/1ps

module hazard_unit(
    input is_load, input [4:0] x_rd, d_rs, d_rt, input reads_a, reads_b,
    output stall,
    input [4:0] x_rs, x_rt, input [31:0] x_a, x_b,
    input m_forwards, input [4:0] m_rd, input [31:0] m_result,
    input w_writes, input [4:0] w_rd, input [31:0] w_data,
    output [31:0] a, b
);
    // Hold IF and ID only if the decoded instruction needs the pending load.
    assign stall = is_load && (x_rd != 0) &&
                   ((reads_a && d_rs == x_rd) || (reads_b && d_rt == x_rd));
    // Prefer the younger matching producer in MEM over the older one in WB.
    assign a = (m_forwards && m_rd == x_rs) ? m_result :
               (w_writes && w_rd == x_rs) ? w_data : x_a;
    assign b = (m_forwards && m_rd == x_rt) ? m_result :
               (w_writes && w_rd == x_rt) ? w_data : x_b;
endmodule
