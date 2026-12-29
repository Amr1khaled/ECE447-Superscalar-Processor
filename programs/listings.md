# Readable instruction listings

Generated from [stored.svh](stored.svh). Change the source vector to edit a test.
Addresses count words. All values in the word column are hexadecimal.
Tests 00 and 01 start their sheet instructions at PC 8 and PC 5 respectively.
The preceding instructions initialize registers. HALT also counts toward retirement.

## 00_dep12

```text
PC   Word       Instruction
00   74000006   ADDI   R4, R0, 6
01   77000002   ADDI   R7, R0, 2
02   71000003   ADDI   R1, R0, 3
03   79000004   ADDI   R9, R0, 4
04   7E000007   ADDI   R14, R0, 7
05   8E010000   LOAD   F14, 0(R0)
06   8B010001   LOAD   F11, 1(R0)
07   87010002   LOAD   F7, 2(R0)
08   04470000   ADD    R4, R4, R7
09   C5EB0000   FADD   F5, F14, F11
10   02440000   ADD    R2, R4, R4
11   7D20FFFD   ADDI   R13, R2, -3
12   CA570000   FADD   F10, F5, F7
13   7340FFFB   ADDI   R3, R4, -5
14   0F310000   ADD    R15, R3, R1
15   DCA50000   FMUL   F12, F10, F5
16   0BF90000   ADD    R11, R15, R9
17   06B90000   ADD    R6, R11, R9
18   78E00008   ADDI   R8, R14, 8
19   7C80FFFF   ADDI   R12, R8, -1
20   F0000000   HALT
```

## 01_rename8

```text
PC   Word       Instruction
00   71000004   ADDI   R1, R0, 4
01   73000008   ADDI   R3, R0, 8
02   72000001   ADDI   R2, R0, 1
03   7A000003   ADDI   R10, R0, 3
04   7D000009   ADDI   R13, R0, 9
05   75100003   ADDI   R5, R1, 3
06   77500001   ADDI   R7, R5, 1
07   08D70000   ADD    R8, R13, R7
08   07330000   ADD    R7, R3, R3
09   7B100007   ADDI   R11, R1, 7
10   0CBA0000   ADD    R12, R11, R10
11   06C70000   ADD    R6, R12, R7
12   7D200042   ADDI   R13, R2, 66
13   F0000000   HALT
```

## 02_bubble

```text
PC   Word       Instruction
00   71000000   ADDI   R1, R0, 0
01   72000007   ADDI   R2, R0, 7
02   7300001F   ADDI   R3, R0, 31
03   84100000   LOAD   R4, 0(R1)
04   85100001   LOAD   R5, 1(R1)
05   16540000   SUB    R6, R5, R4
06   66630000   SRL    R6, R6, R3
07   A0600002   BEQ    R6, R0, +2    # target PC 10
08   90150000   STORE  R5, 0(R1)
09   90140001   STORE  R4, 1(R1)
10   71100001   ADDI   R1, R1, 1
11   A0120001   BEQ    R1, R2, +1    # target PC 13
12   B000FFF6   JUMP   -10    # target PC 3
13   F0000000   HALT
```

## 03_array1

```text
PC   Word       Instruction
00   72000040   ADDI   R2, R0, 64
01   73000007   ADDI   R3, R0, 7
02   84100000   LOAD   R4, 0(R1)
03   04430000   ADD    R4, R4, R3
04   90140000   STORE  R4, 0(R1)
05   71100001   ADDI   R1, R1, 1
06   A0120001   BEQ    R1, R2, +1    # target PC 8
07   B000FFFA   JUMP   -6    # target PC 2
08   F0000000   HALT
```

## 04_array2

```text
PC   Word       Instruction
00   72000040   ADDI   R2, R0, 64
01   73000007   ADDI   R3, R0, 7
02   84100000   LOAD   R4, 0(R1)
03   85100001   LOAD   R5, 1(R1)
04   04430000   ADD    R4, R4, R3
05   05530000   ADD    R5, R5, R3
06   90140000   STORE  R4, 0(R1)
07   90150001   STORE  R5, 1(R1)
08   71100002   ADDI   R1, R1, 2
09   A0120001   BEQ    R1, R2, +1    # target PC 11
10   B000FFF7   JUMP   -9    # target PC 2
11   F0000000   HALT
```

## 05_array4

```text
PC   Word       Instruction
00   72000040   ADDI   R2, R0, 64
01   73000007   ADDI   R3, R0, 7
02   84100000   LOAD   R4, 0(R1)
03   85100001   LOAD   R5, 1(R1)
04   86100002   LOAD   R6, 2(R1)
05   87100003   LOAD   R7, 3(R1)
06   04430000   ADD    R4, R4, R3
07   05530000   ADD    R5, R5, R3
08   06630000   ADD    R6, R6, R3
09   07730000   ADD    R7, R7, R3
10   90140000   STORE  R4, 0(R1)
11   90150001   STORE  R5, 1(R1)
12   90160002   STORE  R6, 2(R1)
13   90170003   STORE  R7, 3(R1)
14   71100004   ADDI   R1, R1, 4
15   A0120001   BEQ    R1, R2, +1    # target PC 17
16   B000FFF1   JUMP   -15    # target PC 2
17   F0000000   HALT
```

## 07_war

```text
PC   Word       Instruction
00   71000007   ADDI   R1, R0, 7
01   42110000   MUL    R2, R1, R1
02   03210000   ADD    R3, R2, R1
03   71000006   ADDI   R1, R0, 6
04   75100002   ADDI   R5, R1, 2
05   F0000000   HALT
```

## 08_waw

```text
PC   Word       Instruction
00   71000008   ADDI   R1, R0, 8
01   42110000   MUL    R2, R1, R1
02   72000003   ADDI   R2, R0, 3
03   73200001   ADDI   R3, R2, 1
04   F0000000   HALT
```

## 14_jump

```text
PC   Word       Instruction
00   B0000002   JUMP   +2    # target PC 3
01   F0000000   HALT
```

## 20_policy_ab

```text
PC   Word       Instruction
00   71000003   ADDI   R1, R0, 3
01   42110000   MUL    R2, R1, R1
02   74000005   ADDI   R4, R0, 5
03   75400002   ADDI   R5, R4, 2
04   76500001   ADDI   R6, R5, 1
05   77600001   ADDI   R7, R6, 1
06   78700001   ADDI   R8, R7, 1
07   79800001   ADDI   R9, R8, 1
08   F0000000   HALT
```
