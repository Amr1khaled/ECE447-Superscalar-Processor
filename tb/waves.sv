`timescale 1ns/1ps
// ----------------------------------------------------------- SIMPLE WAVEFORMS
// The only signals in the waveform file, with readable names.
// policy_number: 0 scalar, 1 A, 2 B, 3 C (see the list above). policy, unit0 and
// unit1 are text, so they need the ASCII radix.
module waves(
    input clk, reset, input [7:0] test, input [3:0] policy_number,
    input [8*12:1] policy,
    input [15:0] cycle, input [7:0] fetch_pc, window_used,
    input [2:0] issued, input [7:0] pc0, input [8*4:1] unit0,
    input [7:0] pc1, input [8*4:1] unit1, input [2:0] committed,
    input wait_data, wait_unit, branch_redirect, input done
);
endmodule
