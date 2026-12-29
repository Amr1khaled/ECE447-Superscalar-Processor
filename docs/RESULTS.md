# Results from the corrected testbench

These are reference measurements from Icarus Verilog 12.0, seed 447. The full run covers 30 stored programs and 10 generated programs in nine configurations for each width. It compares 32 registers, 256 RAM words and the committed instruction count to the sequential model. It also checks issue dependencies and verifies the isolated branch and jump recovery counts.

| Width | Program and policy checks | Log | Metrics | Selected issue traces |
|---|---:|---|---|---|
| 2 | 360 passed | [Log](evidence/log-w2.txt) | [CSV](evidence/summary-w2.csv) | [CSV](evidence/cycles-w2.csv) |
| 4 | 360 passed | [Log](evidence/log-w4.txt) | [CSV](evidence/summary-w4.csv) | [CSV](evidence/cycles-w4.csv) |

## Two-wide processor

All cycle counts include setup, pipeline fill, drain and HALT. Speedup = scalar cycles divided by cycles for the same program on the selected policy. CPI = cycles divided by committed instructions. IPC is the reciprocal of CPI.

| Program | Retired | Scalar | A | B | C | C speedup |
|---|---:|---:|---:|---:|---:|---:|
| 00 · Dependency | 21 | 32 | 21 | 20 | 20 | 1.60× |
| 01 · Renaming | 14 | 18 | 14 | 14 | 13 | 1.38× |
| 02 · Bubble pass | 71 | 98 | 95 | 95 | 79 | 1.24× |
| 03 · Array ×1 | 386 | 582 | 457 | 457 | 388 | 1.50× |
| 04 · Array ×2 | 290 | 358 | 265 | 265 | 229 | 1.56× |
| 05 · Array ×4 | 242 | 278 | 201 | 201 | 183 | 1.52× |

## Four observations for a live demonstration

1. **Earlier use of an independent addition.** In test 20 the multiply at PC 1 and the addition at PC 2 start together in cycle 4. PC 3 uses PC 2's result in cycle 5 under B and cycle 7 under A. Total time falls from 13 to 11 cycles. See [the instructions](../programs/listings.md#20_policy_ab).
2. **Renaming can help even when one benchmark ties.** At width 2, test 01 takes 13 cycles with or without renaming. Test 07 (WAR) drops from 11 to 10 and test 08 (WAW) from 11 to 8. At width 4, test 01 drops from 11 to 10. Compare on and off within a single width to isolate renaming.
3. **Loop unrolling reduces bookkeeping.** The three array programs process the same 64 words. Unrolling by four lowers C from 388 to 183 cycles. One load/store port still limits how quickly memory operations can start.
4. **A jump and its recovery happen at different times.** In test 14 under A, JUMP issues in cycle 3. Cycle 4 is empty as the target moves through decode. The target issues in cycle 5. There is one empty recovery cycle. The scalar takes two empty recovery cycles.

## Reading the measurements

- In the summary, `stall_*` counts cycles with no useful issue. The `slots_*` columns count missing starts including partially used cycles. The monitor assigns a single primary cause per cycle. A redirect can overlap useful work.
- INT, FP and LSU percentages count operations issued divided by the number of possible starts. Do not interpret them as the fraction of clock edges spent inside a multiply.
- The trace contains selected dual runs for tests 00, 01, 07, 08, 09, 14 and 20. After the first six columns each extra field gives an issued PC and unit. Cause codes 0, 1, 2 and 3 mean other, data, resource and branch respectively.
- Use the waveform only for programs 00, 01 and 02. In the combined two-wide log, program 00 under A runs from 630 to 841 ns. Recheck the time ranges at the end of the log whenever you change a setting.

## Cycle tables

Rows show work starting in that cycle, in the format PC and unit. An em dash means no useful issue. A check mark means the run ended before this cycle. The table includes register setup and HALT.

### 00 · Dependency, two-wide

| Cycle | A | B | C |
|---:|---|---|---|
| 1 | — | — | — |
| 2 | — | — | — |
| 3 | 0 INT0 · 1 INT1 | 0 INT0 · 1 INT1 | 0 INT0 · 1 INT1 |
| 4 | 2 INT0 · 3 INT1 | 2 INT0 · 3 INT1 | 2 INT0 · 3 INT1 |
| 5 | 4 INT0 · 5 LSU | 4 INT0 · 5 LSU | 4 INT0 · 5 LSU |
| 6 | 6 LSU | 6 LSU | 6 LSU |
| 7 | 7 LSU · 8 INT0 | 7 LSU · 8 INT0 | 7 LSU · 8 INT0 |
| 8 | 9 FP | 9 FP · 10 INT0 | 9 FP · 10 INT0 |
| 9 | 10 INT0 | 11 INT0 | 11 INT0 · 13 INT1 |
| 10 | — | — | 14 INT0 |
| 11 | 11 INT0 · 12 FP | 12 FP · 13 INT0 | 12 FP |
| 12 | 13 INT0 | 14 INT0 | 16 INT0 |
| 13 | — | — | 17 INT0 · 18 INT1 |
| 14 | 14 INT0 · 15 FP | 15 FP · 16 INT0 | 15 FP · 19 INT0 |
| 15 | 16 INT0 | 17 INT0 · 18 INT1 | 20 CTRL |
| 16 | — | 19 INT0 · 20 CTRL | — |
| 17 | — | — | — |
| 18 | 17 INT0 · 18 INT1 | — | — |
| 19 | 19 INT0 · 20 CTRL | — | — |
| 20 | — | — | — |
| 21 | — | ✓ | ✓ |

### 01 · Renaming, two-wide

| Cycle | A | B | C-norename | C |
|---:|---|---|---|---|
| 1 | — | — | — | — |
| 2 | — | — | — | — |
| 3 | 0 INT0 · 1 INT1 | 0 INT0 · 1 INT1 | 0 INT0 · 1 INT1 | 0 INT0 · 1 INT1 |
| 4 | 2 INT0 · 3 INT1 | 2 INT0 · 3 INT1 | 2 INT0 · 3 INT1 | 2 INT0 · 3 INT1 |
| 5 | 4 INT0 · 5 INT1 | 4 INT0 · 5 INT1 | 4 INT0 · 5 INT1 | 4 INT0 · 5 INT1 |
| 6 | 6 INT0 | 6 INT0 | 6 INT0 | 6 INT0 |
| 7 | 7 INT0 | 7 INT0 | 7 INT0 · 9 INT1 | 7 INT0 · 8 INT1 |
| 8 | — | — | 10 INT0 | 9 INT0 |
| 9 | 8 INT0 · 9 INT1 | 8 INT0 · 9 INT1 | 8 INT0 · 12 INT1 | 10 INT0 · 12 INT1 |
| 10 | 10 INT0 | 10 INT0 | 11 INT0 · 13 CTRL | 11 INT0 · 13 CTRL |
| 11 | 11 INT0 · 12 INT1 | 11 INT0 · 12 INT1 | — | — |
| 12 | 13 CTRL | 13 CTRL | — | — |
| 13 | — | — | — | — |
| 14 | — | — | ✓ | ✓ |

### 01 · Renaming, four-wide

| Cycle | C-norename | C |
|---:|---|---|
| 1 | — | — |
| 2 | — | — |
| 3 | 0 INT0 · 1 INT1 · 2 INT2 · 3 INT3 | 0 INT0 · 1 INT1 · 2 INT2 · 3 INT3 |
| 4 | 4 INT0 · 5 INT1 | 4 INT0 · 5 INT1 |
| 5 | 6 INT0 | 6 INT0 |
| 6 | 7 INT0 · 9 INT1 | 7 INT0 · 8 INT1 · 9 INT2 |
| 7 | 10 INT0 · 12 INT1 · 13 CTRL | 10 INT0 · 12 INT1 · 13 CTRL |
| 8 | 8 INT0 | 11 INT0 |
| 9 | 11 INT0 | — |
| 10 | — | — |
| 11 | — | ✓ |

### 20 · A versus B, two-wide

| Cycle | A | B |
|---:|---|---|
| 1 | — | — |
| 2 | — | — |
| 3 | 0 INT0 | 0 INT0 |
| 4 | 1 INT0 · 2 INT1 | 1 INT0 · 2 INT1 |
| 5 | — | 3 INT0 |
| 6 | — | 4 INT0 |
| 7 | 3 INT0 | 5 INT0 |
| 8 | 4 INT0 | 6 INT0 |
| 9 | 5 INT0 | 7 INT0 · 8 CTRL |
| 10 | 6 INT0 | — |
| 11 | 7 INT0 · 8 CTRL | — |
| 12 | — | ✓ |
| 13 | — | ✓ |
