# =============================================================================
# count_sign_mismatch.s -- count the indices where two arrays differ in sign
# =============================================================================
#
# What it computes
#   count_sign_mismatch(a0 = &A[0], a1 = &B[0], a2 = n)
#     -> a0 = number of indices i in [0, n) such that A[i] and B[i] have
#             different signs.
#   "Sign" means the two's complement sign bit: 0 counts as non-negative,
#   so (0, -1) is a mismatch while (0, 5) is not.
#
# Algorithm: branch-free sign comparison
#   In two's complement the sign of a word is just its bit 31. Two numbers
#   have different signs exactly when their bit 31 differ, i.e. when bit 31
#   of (A[i] XOR B[i]) is 1. A logical shift right by 31 (`srli`) moves that
#   bit to position 0 and clears all the others, giving 0 or 1, which is
#   added straight into the counter. The loop body therefore contains no
#   data-dependent branch at all -- a classic bit trick.
#
# Register convention (leaf routine)
#   in : a0 = A, a1 = B (both word aligned), a2 = n
#   out: a0 = count
#   t0 = count, t1 = end of A, t2 = A[i], t3 = B[i]
#   a0 and a1 are used directly as the two moving pointers: argument
#   registers are caller-saved, so the routine may freely overwrite them.
#
# Course link
#   Bitwise logic (XOR as "difference detector"), logical vs arithmetic
#   shifts (srli fills with zeros, srai would replicate the sign and give
#   -1 instead of 1), and walking two arrays in lock-step in memory.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# count_sign_mismatch(a0 = A, a1 = B, a2 = n) -> a0 = count
# -----------------------------------------------------------------------------
count_sign_mismatch:
        li      t0, 0               # t0 = counter
        slli    t1, a2, 2           # 4*n bytes
        add     t1, a0, t1          # t1 = end pointer of A
csm_loop:
        bgeu    a0, t1, csm_done
        lw      t2, 0(a0)           # A[i]
        lw      t3, 0(a1)           # B[i]
        xor     t2, t2, t3          # bit 31 = 1 <=> signs differ
        srli    t2, t2, 31          # isolate it: 0 or 1
        add     t0, t0, t2          # count += mismatch
        addi    a0, a0, 4
        addi    a1, a1, 4
        j       csm_loop
csm_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
# Demo: mismatches at indices 1 (-4 vs 2), 3 (0 vs -1) and 4 (INT_MIN vs 9).
# Expected a0 = 3.
# -----------------------------------------------------------------------------
        .data
demo_a:
        .word   1, -4, 7, 0, 0x80000000, -2
demo_b:
        .word   5, 2, 8, -1, 9, -3

        .text
_start:
        la      a0, demo_a
        la      a1, demo_b
        li      a2, 6
        call    count_sign_mismatch
        mv      s0, a0
        li      a7, 1
        ecall
        li      a7, 10
        ecall
