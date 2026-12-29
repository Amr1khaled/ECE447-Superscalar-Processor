# Instruction Scheduling Policies

## Policy A

Instructions are issued in program order.
A result cannot be used until all older
results are ready.

## Policy B

Instructions are also issued in program order.
However, results can be used as soon as they
become available.

## Performance Comparison

| Program | Policy A | Policy B |
|---|---:|---:|
| dep12 | 21 cycles | 20 cycles |
| rename8 | 14 cycles | 14 cycles |
| bubble | 95 cycles | 95 cycles |
| policy_ab | 13 cycles | 11 cycles |

## Conclusion

Policy B reduces unnecessary waiting by allowing
instructions to use available results earlier.
The improvement depends on the dependencies
between instructions.
