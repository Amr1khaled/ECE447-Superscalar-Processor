# From instruction to result

## A short example

Open [test 20](../programs/listings.md#20_policy_ab). PC 0 sets R1 to 3. PC 1 multiplies R1 by itself, producing 9. PC 2 independently sets R4 to 5. PC 3 adds 2 to R4 and produces 7. It needs the addition, so it can run while the older multiplication is still in progress under policy B. The final R9 must be 11 under both policies.

## Instruction format

| Bits | Use |
|---|---|
| 31–28 | Operation |
| 27–24 | Destination or STORE bank selector in bit 24 |
| 23–20 | First source or integer address base |
| 19–16 | Second source or LOAD bank selector in bit 16 |
| 15–0 | Signed immediate in instructions that use it |

See [isa.svh](../rtl/isa.svh) for opcodes and [decoder.sv](../rtl/decoder.sv) for source selection. R0 is fixed at zero. F0 can be written. Integer registers R0–R15 and floating-point registers F0–F15 share a five-bit internal register index. Addresses count 32-bit words. ROM and RAM each have 256 words. BEQ and JUMP target the current PC plus one plus a signed displacement. A sequential fetch predicts a branch will fall through.

## Scalar

[scalar_cpu.sv](../rtl/scalar_cpu.sv) uses fetch, decode, execute, memory and write-back. Bypassing forwards an ALU result to the next instruction. A load followed by an immediate consumer inserts one bubble. An explicit NOP still commits. MUL and FADD occupy execute for three clocks, FMUL for four. The scalar pipeline holds younger instructions while execute is busy.

## Superscalar

```mermaid
flowchart TD
    F["Fetch sequential words"] --> D["Decode and resolve JUMP"]
    D --> Q["Eight-slot instruction window"]
    Q --> I["Check tags, readiness and unit availability"]
    I --> A["Integer ALUs"]
    I --> P["FP add or multiply"]
    I --> M["One load/store unit"]
    A --> R["Physical results by slot"]
    P --> R
    M --> R
    R --> C["Commit in program order"]
    R --> |Forward| I
    C --> |Free slots| Q
    A --> |Taken BEQ| F
    D --> |JUMP target| F
```

[dual.sv](../rtl/dual.sv) keeps the decode latch, window, execute latches and commit logic separate. A taken BEQ discards younger work. Memory operations issue in order and loads wait for older stores to commit. The default machine has two integer lanes, one floating-point unit and one load/store unit.

| Policy | Issue | When a result becomes usable | Retirement |
|---|---|---|---|
| A | In order | In order | In order |
| B | In order | On completion | In order |
| C | Oldest ready first, can skip blocked work | On completion | In order |

Each active window slot also stores a physical result. The scheduler rebuilds the register alias table in program order. It checks sources before assigning each destination. Tags 0–7 identify slots and 8 means the committed register. Renaming preserves earlier values across a younger write, removing false WAR and WAW dependencies. A real RAW dependency still requires its producer's result.

## Model boundaries

- The dual core computes results combinationally and delays their availability to model latency. Cycle counts alone cannot establish operating frequency.
- The FP implementation uses binary32, rounds to nearest even, flushes subnormals to zero and omits exception flags.
- The two extra unit-latency configurations are sensitivity experiments. The scalar still has a load-use wait while C-unitlat removes its extra load delay. Use the standard scalar, A, B and C for main comparisons.
- The sheet examples map writable R0 to R13. The 12-instruction example also maps R16 and R20 to R11 and R12. Confirm the bubble-pass example against the exact lecture listing before submission.
