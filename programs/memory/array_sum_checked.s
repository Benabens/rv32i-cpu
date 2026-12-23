# =============================================================================
# array_sum_checked.s -- array sum that stops at the first signed overflow
# =============================================================================
#
# What it computes
#   array_sum_checked(a0 = &A[0], a1 = n) returns three values:
#     a0 = partial sum A[0] + ... + A[k-1]   (always a correct int32 value)
#     a1 = 1 if adding A[k] overflowed, 0 if the whole array was summed
#     a2 = k = index of the element whose addition overflowed, or n if none
#   When there is no overflow, a0 is simply the exact sum of the array.
#
# Algorithm: detecting signed overflow without flags
#   RISC-V has no carry or overflow flag: `add` just returns the low 32 bits.
#   Overflow must be recomputed from the operands. For r = s + x:
#     - adding two numbers of opposite signs can never overflow;
#     - adding two numbers of the same sign overflows exactly when the
#       result has the opposite sign.
#   Both rules are captured by one expression:
#       overflow  <=>  ((s XOR r) AND (x XOR r)) has its sign bit set
#   i.e. r differs in sign from *both* operands. The sign bit is tested with
#   `bltz` (a negative word is one whose bit 31 is 1). Only when no overflow
#   happened is the new sum committed; otherwise the old partial sum is
#   returned together with the index of the offending element.
#
# Register convention (leaf routine, temporaries only)
#   in : a0 = base address (word aligned), a1 = n (unsigned count)
#   out: a0 = partial sum, a1 = overflow flag (0/1), a2 = index k
#   t0 = sum, t1 = i, t2 = A[i], t3 = &A[i], t4 = candidate sum, t5/t6 scratch
#   Returning several values in a0, a1, a2 is allowed by the ABI (a0-a7 are
#   both argument and return registers).
#
# Course link
#   Two's complement arithmetic (the same adder serves signed and unsigned
#   numbers, overflow is a matter of interpretation) combined with sequential
#   word loads from memory.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# array_sum_checked(a0 = base, a1 = n) -> a0 = sum, a1 = overflow, a2 = index
# -----------------------------------------------------------------------------
array_sum_checked:
        li      t0, 0               # t0 = committed partial sum
        li      t1, 0               # t1 = index i
        mv      t3, a0              # t3 = pointer to A[i]
asc_loop:
        bgeu    t1, a1, asc_ok      # i == n: every element was added
        lw      t2, 0(t3)           # t2 = A[i]
        add     t4, t0, t2          # t4 = candidate sum (low 32 bits)
        xor     t5, t0, t4          # sign of t5 = sign(sum) != sign(result)
        xor     t6, t2, t4          # sign of t6 = sign(A[i]) != sign(result)
        and     t5, t5, t6          # negative <=> result differs from both
        bltz    t5, asc_overflow
        mv      t0, t4              # no overflow: commit the new sum
        addi    t1, t1, 1           # i++
        addi    t3, t3, 4           # next word
        j       asc_loop
asc_overflow:
        mv      a0, t0              # sum before the offending element
        li      a1, 1               # overflow flag
        mv      a2, t1              # index of the offending element
        ret
asc_ok:
        mv      a0, t0              # exact sum
        li      a1, 0               # no overflow
        mv      a2, t1              # = n
        ret

# -----------------------------------------------------------------------------
# Demo: 0x7FFFFFF0 + 10 is fine, adding 100 overflows at index 2.
# Expected: a0 = 0x7FFFFFFA (2147483642), a1 = 1, a2 = 2.
# -----------------------------------------------------------------------------
        .data
demo_array:
        .word   0x7FFFFFF0, 10, 100, -5

        .text
_start:
        la      a0, demo_array
        li      a1, 4
        call    array_sum_checked
        mv      s0, a0              # partial sum
        mv      s1, a1              # overflow flag
        mv      s2, a2              # index
        li      a7, 1               # print the partial sum
        ecall
        li      a0, 10              # newline
        li      a7, 11
        ecall
        li      a7, 10
        ecall
