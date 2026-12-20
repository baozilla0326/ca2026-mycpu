// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli    t0, a0, 10          # 1197 = 1024 + 128 + 32 + 8 + 4 + 1
    slli    t1, a0, 7
    add     t0, t0, t1
    slli    t1, a0, 5
    add     t0, t0, t1
    slli    t1, a0, 3
    add     t0, t0, t1
    slli    t1, a0, 2
    add     t0, t0, t1
    add     t0, t0, a0
    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7           # 130 = 128 + 2
    slli    t1, a0, 1
    add     t0, t0, t1
    lui     t1, %hi(quiz_states)
    addi    t1, t1, %lo(quiz_states)
    add     a0, t0, t1
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    lui     t3, %hi(quiz_states)
    addi    t3, t3, %lo(quiz_states)
    slli    t0, a0, 7           # the address of an element: 130 * i + quiz_states
    slli    t1, a0, 1
    add     t0, t0, t1
    add     a0, t0, t3
    slli    t0, a1, 7
    slli    t1, a1, 1
    add     t0, t0, t1
    add     a1, t0, t3
    .irp    off, 0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 60, 64, 68, 72, 76, 80, 84, 88, 92, 96, 100, 104, 108, 112, 116, 120, 124
    lw      t2, \off(a1)       # 32 words
    sw      t2, \off(a0)
    .endr
    lh      t2, 128(a1)         # and the last halfword
    sh      t2, 128(a0)
    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    srai    t2, a1, 31          # all ones if b is negative
    xor     a1, a1, t2
    sub     a1, a1, t2          # |b|
    li      t1, 0               # result
1:  beqz    a1, 3f              # no bits of |b| left
    andi    t0, a1, 1
    beqz    t0, 2f
    add     t1, t1, a0          # this bit of |b| is 1: add a
2:  slli    a0, a0, 1
    srli    a1, a1, 1
    j       1b
3:  xor     t1, t1, t2          # negate the result if b was negative
    sub     a0, t1, t2
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    addi    sp, sp, -32
    sw      ra, 0(sp)
    sw      s0, 4(sp)
    sw      s1, 8(sp)
    sw      s2, 12(sp)
    sw      s3, 16(sp)
    sw      s4, 20(sp)
    mv      s0, a0              # u
    mv      s1, a1              # the tables: W at 0, B at 16, V at 32, B2 at 48, TAB at 50
    lh      t0, 48(s1)
    slli    s2, t0, 12          # acc = B2 * 4096
    li      s3, 0               # byte offset of neuron j (2 * j)
.Lnet_loop:
    add     t0, s1, s3
    lh      a0, 0(t0)           # W[j]
    mv      a1, s0
    jal     ra, quiz_mul16      # W[j] * u
    srai    a0, a0, 12
    add     t0, s1, s3
    lh      t1, 16(t0)          # B[j]
    add     a0, a0, t1          # z
    li      t1, 16384
    add     a0, a0, t1          # t = z + 16384, limited to 0 .. 32767
    bgez    a0, .Lnet_low
    li      a0, 0
.Lnet_low:
    li      t1, 32767
    bge     t1, a0, .Lnet_high
    mv      a0, t1
.Lnet_high:
    srli    t2, a0, 10          # i, the cell
    andi    s4, a0, 1023        # f, the place in the cell
    slli    t2, t2, 1
    add     t2, t2, s1
    lh      t3, 50(t2)          # TAB[i]
    lh      t4, 52(t2)          # TAB[i + 1]
    sub     a0, t4, t3
    mv      a1, s4
    jal     ra, quiz_mul16      # (TAB[i + 1] - TAB[i]) * f; t3 survives (leaf)
    srai    a0, a0, 10
    add     a1, a0, t3          # act = TAB[i] + ...
    add     t0, s1, s3
    lh      a0, 32(t0)          # V[j]
    jal     ra, quiz_mul16      # V[j] * act
    add     s2, s2, a0
    addi    s3, s3, 2
    li      t0, 16
    bne     s3, t0, .Lnet_loop
    srai    a0, s2, 12
    lw      ra, 0(sp)
    lw      s0, 4(sp)
    lw      s1, 8(sp)
    lw      s2, 12(sp)
    lw      s3, 16(sp)
    lw      s4, 20(sp)
    addi    sp, sp, 32
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    bnez    a0, 1f
    mv      a0, a1              # level 0: just x
    ret
1:  addi    sp, sp, -16         # the ABI's smallest frame keeps sp 16-byte aligned
    sw      ra, 0(sp)
    xor     t0, a0, a1          # this level's term, needed after the call
    sw      t0, 4(sp)
    addi    a0, a0, -1
    jal     ra, quiz_dfs        # the levels below (a1 = x is not changed)
    lw      t0, 4(sp)
    add     a0, a0, t0
    lw      ra, 0(sp)
    addi    sp, sp, 16
    ret
    .size quiz_dfs, .-quiz_dfs
