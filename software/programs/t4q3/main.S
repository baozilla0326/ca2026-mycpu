// SPDX-License-Identifier: MIT
// T4 Q3: serialization. A loop of four instructions, 100 times: an addi, a nop,
// a csrr of mhpmcounter7 and a bnez back to the top. The csrr waits in ID until
// EX and MEM are empty, and nothing younger leaves ID before it has committed,
// so each iteration pays for it. main returns 0.
//
// Class privileged: reads a machine-mode counter, MyCPU with Zicsr only.

    .text
    .globl main
    .type main, @function
main:
    addi    sp, sp, -16
    sw      ra, 12(sp)
    li      s1, 100             // the iterations left
top:
    addi    s1, s1, -1
    nop
    .option push
    .option arch, +zicsr
    csrr    t0, mhpmcounter7    // the serializing instruction
    .option pop
    bnez    s1, top             // taken but the last time
    la      a0, ok
    call    puts
    li      a0, 0
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size main, . - main

    .section .rodata
ok:
    .string "t4q3: 100 iterations of addi, nop, csrr, bnez"
