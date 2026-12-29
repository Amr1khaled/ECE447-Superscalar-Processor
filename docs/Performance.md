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
