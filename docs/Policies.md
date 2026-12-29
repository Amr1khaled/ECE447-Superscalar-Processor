# Instruction Scheduling Policies

## Policy A

Instructions are issued in program order.
A result cannot be used until all older
results are ready.

## Policy B

Instructions are also issued in program order.
However, results can be used as soon as they
become available.

## Policy C

Instructions can be issued out of program order.
The oldest ready instruction is selected first,
and register renaming removes WAR and WAW
dependencies.

All three policies commit results in program order.

## Performance Comparison

| Program | Policy A | Policy B | Policy C |
|---|---:|---:|---:|
| dep12 | 21 cycles | 20 cycles | 20 cycles |
| rename8 | 14 cycles | 14 cycles | 13 cycles |
| bubble | 95 cycles | 95 cycles | 79 cycles |
| policy_ab | 13 cycles | 11 cycles | 11 cycles |

## Conclusion

Policy B reduces unnecessary waiting by allowing
instructions to use available results earlier.
The improvement depends on the dependencies
between instructions.
