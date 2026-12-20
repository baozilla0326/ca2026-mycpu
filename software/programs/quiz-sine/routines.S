// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    andi    t0, t0, 1           # the lowest bit that is kept
    li      t1, 0x7fff
    add     a0, a0, t1          # a carry into the kept part rounds up
    add     a0, a0, t0          # a tie rounds to even
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    t0, a0, 11
    andi    a1, t0, 1           # the half turn bit: the sine is negative
    andi    t0, a0, 0x7ff       # p, the position in the half turn
    li      t1, 1024
    bgeu    t1, t0, 1f          # p <= Q: r = p
    li      t1, 2048
    sub     t0, t1, t0          # mirrored: r = 2Q - p
1:  mv      a0, t0
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    addi    sp, sp, -4
    sw      ra, 0(sp)           # a call below overwrites ra
    jal     ra, quiz_mulu_s     # a0 = x * y
    srli    a0, a0, 15
    lw      ra, 0(sp)
    addi    sp, sp, 4
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    addi    sp, sp, -12
    sw      ra, 0(sp)
    slli    a0, a0, 5           # u = x * 2^15 / Q
    sw      a0, 4(sp)           # keep u
    mv      a1, a0
    jal     ra, quiz_mulq15     # u2 = (u * u) >> 15
    sw      a0, 8(sp)           # keep u2
    li      a1, 2269            # C = B - 18653
    jal     ra, quiz_mulq15     # (C * u2) >> 15
    li      t0, 20922           # B, from A - B + C = 2^15 and A - 3B + 5C = 0
    sub     a0, t0, a0          # t = B - ((C * u2) >> 15)
    mv      a1, a0
    lw      a0, 8(sp)
    jal     ra, quiz_mulq15     # (u2 * t) >> 15
    li      t0, 51421           # A
    sub     a0, t0, a0          # t = A - ((u2 * t) >> 15)
    mv      a1, a0
    lw      a0, 4(sp)
    jal     ra, quiz_mulq15     # p = (u * t) >> 15
    lw      ra, 0(sp)
    addi    sp, sp, 12
    ret
    .size quiz_sinq, .-quiz_sinq

    # a0 = a0 * a1 modulo 2^32 by shifts and adds (the same loop as quiz_mulu of
    # quiz-arith, which is another file); uses t0 and t1 only
    .type quiz_mulu_s, @function
quiz_mulu_s:
    li      t1, 0
1:  beqz    a1, 3f
    andi    t0, a1, 1
    beqz    t0, 2f
    add     t1, t1, a0
2:  slli    a0, a0, 1
    srli    a1, a1, 1
    j       1b
3:  mv      a0, t1
    ret
    .size quiz_mulu_s, .-quiz_mulu_s
