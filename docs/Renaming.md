# Register Renaming and Data Hazards
## Types of Hazards
- RAW: Read After Write.
- WAR: Write After Read.
- WAW: Write After Write.
## Register Renaming
Register renaming assigns different physical
storage locations to results that use the
same architectural register.

It removes false dependencies caused by
WAR and WAW hazards. RAW dependencies remain
because instructions need actual results.

## Simulation Results
| Program | Without Renaming | With Renaming |
|---|---:|---:|
| rename8 | 13 cycles | 13 cycles |
| WAR | 11 cycles | 10 cycles |
| WAW | 11 cycles | 8 cycles |
| array1 | 457 cycles | 388 cycles |

## Conclusion
Register renaming improved performance in
several programs by allowing independent
instructions to execute earlier. However,
the improvement depends on available execution
units and instruction dependencies.
then commit
after u commit write this in the commit message


Analyze register renaming and data hazards
