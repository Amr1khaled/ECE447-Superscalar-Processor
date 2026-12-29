# Processor Verification

## Testing Method

The processor was tested using Icarus Verilog.
The testbench compares the processor's register
and memory values against a reference model.

## Simulation Results

| Test Category | Programs |
|---|---:|
| Mandatory programs | 6 |
| Directed and stored tests | 24 |
| Random programs | 10 |
| Total | 40 |

Each program was executed under nine configurations,
giving 360 simulation runs.

All 360 runs passed with zero errors.

## Waveform Analysis

The table shows the dep12 program under Policy B
at issue width two.

| Cycle | Issued | Committed | Data wait |
|---|---:|---:|---|
| 8 | 2 | 1 | No |
| 9 | 1 | 2 | Yes |
| 10 | 0 | 0 | Yes |

## Conclusion

All 360 simulation runs passed with zero errors.
In cycle 8, two independent instructions were issued
together using the integer ALU and floating-point unit.
In cycle 10, the processor stalled because the required
data was not ready.

These results show that the processor can execute
independent instructions in parallel while correctly
handling data dependencies.
