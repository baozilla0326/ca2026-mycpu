// SPDX-License-Identifier: MIT
// T5 Q3: a device access. Two loops of 100 stores each, with the same three
// instructions (sw, addi, bnez): the first stores to a RAM word, the second to
// the PUTC register of SimCtrl (0x10001004, a device behind a MemPortSlave).
// Their retire logs show what a store to each of them costs. The second loop
// prints 100 x, then a newline. main returns 0.
//
// Class privileged: stores to SimCtrl directly, MyCPU SoC only.

    .text
    .globl main
    .type main, @function
main:
    addi    sp, sp, -16
    sw      ra, 12(sp)
    la      t1, cell
    li      s1, 100             // stores to the RAM
    li      t0, 0x55
1:
    sw      t0, 0(t1)
    addi    s1, s1, -1
    bnez    s1, 1b
    li      t2, 0x10001004      // SimCtrl PUTC
    li      s1, 100             // stores to the device
    li      t0, 'x'
2:
    sw      t0, 0(t2)
    addi    s1, s1, -1
    bnez    s1, 2b
    li      t0, 10
    sw      t0, 0(t2)           // the newline
    la      a0, ok
    call    puts
    li      a0, 0
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size main, . - main

    .data
    .balign 4
cell:
    .word   0

    .section .rodata
ok:
    .string "t5q3: 100 stores to the RAM and 100 stores to PUTC"
