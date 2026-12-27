# =============================================================================
# matrix_max.s -- largest element of a matrix and its (row, column) position
# =============================================================================
#
# What it computes
#   matrix_max(a0 = &M[0][0], a1 = R, a2 = C)
#     -> a0 = max value, a1 = its row index, a2 = its column index
#   M is an R x C matrix of signed words stored in *row-major* order:
#   element M[i][j] lives at address base + 4*(i*C + j).
#   Ties are resolved in favour of the first occurrence in row-major order
#   (smallest row, then smallest column). Precondition: R >= 1 and C >= 1.
#
# Algorithm
#   Because the storage is row-major, visiting M[0][0], M[0][1], ...,
#   M[R-1][C-1] is just walking memory linearly, one word at a time. So the
#   address never has to be computed from (i, j) -- which would need a
#   multiplication i*C that base RV32I does not have. Instead two counters
#   (i, j) are carried along purely for the result: j is incremented after
#   each element and wraps to 0 (with i++) when it reaches C.
#   A strictly-greater comparison (`bgt`) keeps the first maximum on ties.
#
# Register convention (leaf routine)
#   in : a0 = base, a1 = R, a2 = C
#   out: a0 = max, a1 = row, a2 = column
#   t0 = best value, t1 = best row, t2 = best col,
#   t3 = i, t4 = j, t5 = current element, a0 is used as the moving pointer
#
# Course link
#   Memory layout of 2D arrays (row-major), strength reduction (replace the
#   index multiplication by a running pointer), nested loop control.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# matrix_max(a0 = base, a1 = R, a2 = C) -> a0 = max, a1 = row, a2 = col
# -----------------------------------------------------------------------------
matrix_max:
        lw      t0, 0(a0)           # best = M[0][0]
        li      t1, 0               # best row
        li      t2, 0               # best col
        li      t3, 0               # i = 0
mx_row:
        bgeu    t3, a1, mx_done     # all rows visited
        li      t4, 0               # j = 0
mx_col:
        bgeu    t4, a2, mx_next_row
        lw      t5, 0(a0)           # M[i][j]
        ble     t5, t0, mx_skip     # not strictly greater: keep first max
        mv      t0, t5
        mv      t1, t3
        mv      t2, t4
mx_skip:
        addi    a0, a0, 4           # next element in memory = next (i, j)
        addi    t4, t4, 1           # j++
        j       mx_col
mx_next_row:
        addi    t3, t3, 1           # i++
        j       mx_row
mx_done:
        mv      a0, t0
        mv      a1, t1
        mv      a2, t2
        ret

# -----------------------------------------------------------------------------
# Demo: 3 x 4 matrix, maximum 42 appears at (1, 2) and (2, 0).
# Expected: a0 = 42, a1 = 1, a2 = 2 (first occurrence).
# -----------------------------------------------------------------------------
        .data
demo_matrix:
        .word    3, -8, 15,  0
        .word   -1,  7, 42,  9
        .word   42,  4, -6, 11

        .text
_start:
        la      a0, demo_matrix
        li      a1, 3
        li      a2, 4
        call    matrix_max
        mv      s0, a0
        mv      s1, a1
        mv      s2, a2
        li      a7, 10
        ecall
