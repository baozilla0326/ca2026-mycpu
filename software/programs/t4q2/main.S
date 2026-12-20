// SPDX-License-Identifier: MIT
// T4 Q2: one hazard in a loop. The sequence ALU, nop, JALR (an addi that
// writes a1, a nop, and a jalr through a1) runs 100 times: the jalr jumps back
// to the top of the loop, so each iteration costs the stalls and the flush
// bubbles of the sequence. main returns 0.

    .text
    .globl main
    .type main, @function
main:
    addi    sp, sp, -16
    sw      ra, 12(sp)
    li      s1, 100             // the iterations left
    la      t3, top             // where the jalr goes
top:
    beqz    s1, 1f              // not taken but the last time
    addi    s1, s1, -1
    addi    a1, t3, 0           // the ALU instruction of the sequence
    nop
    jalr    zero, 0(a1)         // taken: back to top
1:
    la      a0, ok
    call    puts
    li      a0, 0
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size main, . - main

    .section .rodata
ok:
    .string "t4q2: 100 iterations of addi, nop, jalr"
