// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    li      t1, 0               # result
1:  beqz    a1, 3f              # b is 0: done
    andi    t0, a1, 1           # lowest bit of b
    beqz    t0, 2f              # 0: skip the add
    add     t1, t1, a0          # 1: result += a
2:  slli    a0, a0, 1           # a moves one place up
    srli    a1, a1, 1           # next bit of b
    j       1b
3:  mv      a0, t1
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    addi    sp, sp, -8
    sw      ra, 0(sp)
    xor     t2, a0, a1          # bit 31: the signs differ, the result is negative
    sw      t2, 4(sp)
    srai    t0, a0, 31          # |a|: all ones if negative
    xor     a0, a0, t0
    sub     a0, a0, t0
    srai    t0, a1, 31          # |b|
    xor     a1, a1, t0
    sub     a1, a1, t0
    jal     ra, quiz_mulu       # |a| * |b|, at most 2^30
    li      t0, 0x4000          # half of 2^15: rounds a tie up
    add     a0, a0, t0
    srli    a0, a0, 15
    lw      t2, 4(sp)
    srai    t2, t2, 31          # all ones if the result is negative
    xor     a0, a0, t2          # negate it
    sub     a0, a0, t2
    lw      ra, 0(sp)
    addi    sp, sp, 8
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    li      t0, 0               # remainder
    li      t1, 32              # one step for each bit of n
1:  srli    t2, a0, 31          # the next bit of n
    srli    t3, t0, 31          # the remainder's top bit would fall out
    slli    t0, t0, 1
    or      t0, t0, t2          # pull it into the remainder
    slli    a0, a0, 1           # n moves up; its free low bit takes the quotient bit
    bnez    t3, 3f              # it fell out: the remainder is surely >= d
    bltu    t0, a1, 2f          # remainder < d: quotient bit 0
3:  sub     t0, t0, a1
    ori     a0, a0, 1           # quotient bit 1
2:  addi    t1, t1, -1
    bnez    t1, 1b
    mv      a1, t0
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    li      t0, 0               # r
    li      t3, 0               # r * r
    li      t1, 1               # (r + 1)^2
    li      t2, 3               # the odd number that takes it to the next square
1:  bltu    a0, t1, 2f          # x < (r + 1)^2: r is the answer
    addi    t0, t0, 1           # r + 1 fits
    mv      t3, t1
    add     t1, t1, t2
    addi    t2, t2, 2
    bgeu    t1, t3, 1b          # no wrap around 2^32: go on
2:  sub     a1, a0, t3          # x - r * r
    mv      a0, t0
    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    blt     a0, a1, 1f          # a0 is smaller: keep it
    mv      a0, a1
1:  ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    li      t0, 0               # count
1:  bltz    a0, 2f              # top bit is 1: done
    slli    a0, a0, 1
    addi    t0, t0, 1
    j       1b
2:  mv      a0, t0
    ret
    .size quiz_clz5, .-quiz_clz5
