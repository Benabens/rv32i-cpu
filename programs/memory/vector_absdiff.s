# =============================================================================
# vector_absdiff.s -- element-wise absolute difference, without sub or neg
# =============================================================================
#
# What it computes
#   vector_absdiff(a0 = &A[0], a1 = &B[0], a2 = &C[0], a3 = n)
#     C[i] = |A[i] - B[i]|   for i in [0, n)
#   A and B hold signed 32-bit words. The mathematical difference of two
#   int32 values lies in [-(2^32 - 1), 2^32 - 1], so its absolute value
#   always fits in an *unsigned* 32-bit word: C[i] is exact when read as
#   unsigned (e.g. |INT_MAX - INT_MIN| = 0xFFFFFFFF). No information is lost.
#   Returns nothing useful in a0 (a0 is left as the end of C).
#
# Algorithm: subtraction from first principles
#   The routine deliberately avoids `sub` and `neg` to show how a processor
#   subtracts with an adder: in two's complement,
#       -y = ~y + 1        so        x - y = x + ~y + 1
#   (`not` is `xori rd, rs, -1`, a pure bitwise operation).
#   To get the absolute value without ever overflowing, the routine first
#   compares the operands with a *signed* comparison and always subtracts
#   the smaller from the larger:
#       if A[i] < B[i]:  C[i] = B[i] + ~A[i] + 1
#       else:            C[i] = A[i] + ~B[i] + 1
#   The true result is in [0, 2^32 - 1], so the modulo-2^32 sum computed by
#   the adder is exactly that result.
#
# Register convention (leaf routine)
#   in : a0 = A, a1 = B, a2 = C (output, n words), a3 = n
#   out: C[0..n-1] written; nothing outside C is touched
#   t0 = end of A, t1 = A[i], t2 = B[i], t3 = bigger, t4 = smaller
#
# Course link
#   Two's complement negation (invert and add one), signed comparison
#   (`blt` reads bit 31 as a sign, `bltu` would not), and the
#   load / compute / store pattern on three arrays.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# vector_absdiff(a0 = A, a1 = B, a2 = C, a3 = n)
# -----------------------------------------------------------------------------
vector_absdiff:
        slli    t0, a3, 2
        add     t0, a0, t0          # t0 = end pointer of A
vad_loop:
        bgeu    a0, t0, vad_done
        lw      t1, 0(a0)           # t1 = A[i]
        lw      t2, 0(a1)           # t2 = B[i]
        mv      t3, t1              # assume A[i] >= B[i]: bigger = A[i]
        mv      t4, t2              #                      smaller = B[i]
        bge     t1, t2, vad_ordered # signed comparison
        mv      t3, t2              # otherwise swap roles
        mv      t4, t1
vad_ordered:
        not     t4, t4              # ~smaller
        addi    t4, t4, 1           # ~smaller + 1 = -smaller (two's complement)
        add     t3, t3, t4          # bigger + (-smaller) = bigger - smaller
        sw      t3, 0(a2)           # C[i]
        addi    a0, a0, 4
        addi    a1, a1, 4
        addi    a2, a2, 4
        j       vad_loop
vad_done:
        ret

# -----------------------------------------------------------------------------
# Demo: C = [7, 7, 0, 0xFFFFFFFF]. The last entry is |INT_MAX - INT_MIN|,
# which only fits because C is read as unsigned.
# -----------------------------------------------------------------------------
        .data
demo_a:
        .word   10, -3, 42, 0x7FFFFFFF
demo_b:
        .word   3, 4, 42, 0x80000000
demo_c:
        .space  16

        .text
_start:
        la      a0, demo_a
        la      a1, demo_b
        la      a2, demo_c
        li      a3, 4
        call    vector_absdiff
        la      t0, demo_c
        lw      s0, 0(t0)           # 7
        lw      s1, 4(t0)           # 7
        lw      s2, 8(t0)           # 0
        lw      s3, 12(t0)          # 0xFFFFFFFF
        li      a7, 10
        ecall
