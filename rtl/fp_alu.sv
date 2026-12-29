`include "isa.svh"
`timescale 1ns/1ps

// Simplified binary32 adder/multiplier for a single EX stage.
// Subnormals are flushed to zero. No status flags or selectable rounding modes.
module fp_alu(input multiply, input [31:0] a, b, output reg [31:0] result);
    // Order operands by absolute value so subtraction cannot go negative.
    wire swap = a[30:0] < b[30:0];
    wire [31:0] big_num = swap ? b : a;
    wire [31:0] small_num = swap ? a : b;
    wire [7:0] eb = big_num[30:23], es = small_num[30:23];
    wire [23:0] mb = {1'b1,big_num[22:0]}, ms = {1'b1,small_num[22:0]};
    wire sign = multiply ? (a[31] ^ b[31]) : big_num[31];
    wire [47:0] product = mb * ms;
    wire nan_input = (eb == 255 && |big_num[22:0]) ||
                     (es == 255 && |small_num[22:0]);

    // Preserve discarded bits as a sticky bit when aligning the smaller input.
    function [26:0] shift_sticky;
        input [26:0] value;
        input [7:0] amount;
        reg [26:0] shifted;
        begin
            shifted = value >> amount;
            shifted[0] = shifted[0] | ((shifted << amount) != value);
            shift_sticky = shifted;
        end
    endfunction

    reg [26:0] significand; // 24 retained bits plus guard, round and sticky
    reg [26:0] aligned;
    reg [27:0] total;
    reg [24:0] rounded;
    integer exponent, i;
    always @(*) begin
        i = 0;
        exponent = {24'd0,eb};
        aligned = shift_sticky({ms,3'b0}, eb-es);
        total = 0;
        significand = 0;
        rounded = 0;
        result = 0;
        if (nan_input || (multiply && eb == 255 && es == 0) ||
            (!multiply && es == 255 && a[31] != b[31]))
            result = 32'h7fc00000;  // canonical quiet NaN
        else if (eb == 255) result = {sign,8'hff,23'd0};
        else if (es == 0) begin
            if (multiply) result = {sign,31'd0};
            else if (eb == 0) result = {a[31] & b[31],31'd0};
            else result = big_num;
        end else begin
            if (multiply) begin
                exponent = exponent + {24'd0,es} - 127;
                if (product[47]) begin
                    significand = {product[47:22], |product[21:0]};
                    exponent = exponent + 1;
                end else significand = {product[46:21], |product[20:0]};
            end else begin
                if (a[31] == b[31])
                    total = {1'b0,mb,3'b0} + {1'b0,aligned};
                else total = {1'b0,mb,3'b0} - {1'b0,aligned};
                if (total[27]) begin
                    significand = {total[27:2], |total[1:0]};
                    exponent = exponent + 1;
                end else begin
                    significand = total[26:0];
                    // Cancellation can require several left shifts.
                    for (i=0; i<26; i=i+1)
                        if (!significand[26]) begin
                            significand = significand << 1;
                            exponent = exponent - 1;
                        end
                end
            end
            // Round to nearest. An exact tie rounds to an even low bit.
            rounded = {1'b0,significand[26:3]};
            if (significand[2] && (|significand[1:0] || significand[3]))
                rounded = rounded + 1;
            if (rounded[24]) begin
                rounded = rounded >> 1;
                exponent = exponent + 1;
            end
            if (significand == 0) result = 0;
            else if (exponent <= 0) result = {sign,31'd0};
            else if (exponent >= 255) result = {sign,8'hff,23'd0};
            else result = {sign,exponent[7:0],rounded[22:0]};
        end
    end
endmodule
