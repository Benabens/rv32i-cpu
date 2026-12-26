# =============================================================================
# array_minmax.s -- minimum and maximum of an array of signed words
# =============================================================================
#
# What it computes
#   array_minmax(a0 = &A[0], a1 = n)  ->  a0 = min(A), a1 = max(A)
#   Precondition: n >= 1. An empty array has no minimum or maximum; the
#   routine does not check this (calling it with n = 0 returns A[0]
#   for both, i.e. whatever is stored at the base address).
#
# Algorithm
#   Both extremes are initialised with A[0], then the remaining n-1 elements
#   are scanned once. Each element is compared with the current min and the
#   current max using *signed* branches (`blt` / `bgt`), so that for example
#   -1 (0xFFFFFFFF) is correctly smaller than 1. Using the unsigned forms
#   (`bltu`) would be a typical bug: every negative number would look huge.
#   One pass, 2 comparisons per element.
#
# Register convention (leaf routine)
#   in : a0 = base (word aligned), a1 = n >= 1
#   out: a0 = minimum, a1 = maximum (two return values, as the ABI allows)
#   t0 = min, t1 = max, t2 = end pointer, t3 = current element
#
# Course link
#   Signed vs unsigned comparison in branch instructions; pseudo-instruction
#   `bgt a, b` is just `blt b, a` with the operands swapped.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# array_minmax(a0 = base, a1 = n >= 1) -> a0 = min, a1 = max
# -----------------------------------------------------------------------------
array_minmax:
        lw      t0, 0(a0)           # min = A[0]
        mv      t1, t0              # max = A[0]
        slli    t2, a1, 2
        add     t2, a0, t2          # t2 = end pointer
        addi    a0, a0, 4           # start scanning at A[1]
mm_loop:
        bgeu    a0, t2, mm_done
        lw      t3, 0(a0)
        bge     t3, t0, mm_not_min  # signed: x >= min -> not a new minimum
        mv      t0, t3
mm_not_min:
        ble     t3, t1, mm_not_max  # signed: x <= max -> not a new maximum
        mv      t1, t3
mm_not_max:
        addi    a0, a0, 4
        j       mm_loop
mm_done:
        mv      a0, t0
        mv      a1, t1
        ret

# -----------------------------------------------------------------------------
# Demo: expected a0 = -12 (min), a1 = 33 (max).
# -----------------------------------------------------------------------------
        .data
demo_array:
        .word   5, -12, 33, 0, -1, 7

        .text
_start:
        la      a0, demo_array
        li      a1, 6
        call    array_minmax
        mv      s0, a0
        mv      s1, a1
        li      a7, 10
        ecall
