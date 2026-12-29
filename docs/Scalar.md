# Scalar Processor Architecture

## Pipeline Stages

The scalar processor uses five pipeline stages.

1. IF - Instruction Fetch
   Reads the instruction from instruction memory.

2. ID - Instruction Decode
   Decodes the instruction and reads registers.

3. EX - Execute
   Performs arithmetic and logical operations.

4. MEM - Memory Access
   Reads or writes data memory.

5. WB - Write Back
   Writes the result to the destination register.

## Hazard Handling

Forwarding allows instructions to use results
before they are written back to the register file.

A load-use dependency requires a one-cycle stall
because the loaded data is not available yet.

## Simulation Results

| Program | Instructions | Cycles | CPI |
|---|---:|---:|---:|
| dep12 | 21 | 32 | 1.52 |
| rename8 | 14 | 18 | 1.29 |
| bubble | 71 | 98 | 1.38 |
| array1 | 386 | 582 | 1.51 |

## Conclusion

The scalar processor provides a baseline
for comparing superscalar performance.
Forwarding reduces unnecessary stalls,
while data hazards and branch instructions
can increase execution cycles.
