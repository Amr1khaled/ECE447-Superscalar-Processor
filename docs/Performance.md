# Performance Evaluation
## Performance Metrics

CPI = Total cycles / Committed instructions

IPC = Committed instructions / Total cycles

Speedup = Scalar cycles / Superscalar cycles

## Simulation Results

| Program | Scalar | Policy C | Speedup |
|---|---:|---:|---:|
| dep12 | 32 | 20 | 1.60x |
| rename8 | 18 | 13 | 1.38x |
| bubble | 98 | 79 | 1.24x |
| array1 | 582 | 388 | 1.50x |
| array2 | 358 | 229 | 1.56x |
| array4 | 278 | 183 | 1.52x |

### CPI and IPC under Policy C

| Program | Committed | CPI | IPC |
|---|---:|---:|---:|
| dep12 | 21 | 0.95 | 1.05 |
| rename8 | 14 | 0.93 | 1.08 |
| bubble | 71 | 1.11 | 0.90 |
| array1 | 386 | 1.01 | 0.99 |
| array2 | 290 | 0.79 | 1.27 |
| array4 | 242 | 0.76 | 1.32 |

## Loop Unrolling

The original array loop required 388 cycles
under Policy C. Unrolling by two reduced this
to 229 cycles, while unrolling by four
reduced it to 183 cycles.

## Conclusion

Loop unrolling reduced execution cycles by
decreasing loop overhead and increasing
the number of independent instructions
available for parallel execution.
