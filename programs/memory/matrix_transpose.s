# =============================================================================
# matrix_transpose.s -- transpose an R x C matrix into a separate buffer
# =============================================================================
#
# What it computes
#   matrix_transpose(a0 = &S[0][0], a1 = &D[0][0], a2 = R, a3 = C)
#     D[j][i] = S[i][j]   for 0 <= i < R, 0 <= j < C
#   S is R x C and D is C x R, both row-major arrays of 32-bit words.
#   S and D must not overlap. R = 0 or C = 0 is allowed (nothing is written).
#
# Algorithm
#   Address of S[i][j] = S + 4*(i*C + j), address of D[j][i] = D + 4*(j*R + i).
#   Rather than evaluating these products (no `mul` in RV32I), the routine
#   reads S sequentially (it is row-major, so S[i][0..C-1] are consecutive)
#   and maintains a second pointer into D:
#     - at the start of row i of S, the destination pointer is D + 4*i
#       (that is D[0][i]);
#     - moving from S[i][j] to S[i][j+1] means moving from D[j][i] to
#       D[j+1][i], i.e. one whole row of D further: + 4*R bytes.
#   4*R (the "stride" of D) is computed once with a shift.
#   So the reads are sequential and the writes are strided, which is the
#   usual trade-off of a naive transpose (and the reason caches dislike it).
#
# Register convention (leaf routine)
#   in : a0 = S (source), a1 = D (destination, R*C words), a2 = R, a3 = C
#   out: D filled; nothing outside D is written
#   t0 = stride of D (4*R), t1 = i, t2 = j, t3 = write pointer,
#   t4 = start of column i in D (D + 4*i), t5 = element
#
# Course link
#   Row-major layout, address arithmetic with shifts and adds only,
#   strided memory access, nested loops.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# matrix_transpose(a0 = S, a1 = D, a2 = R, a3 = C)
# -----------------------------------------------------------------------------
matrix_transpose:
        slli    t0, a2, 2           # t0 = 4*R = byte distance between rows of D
        mv      t4, a1              # t4 = &D[0][i], starts at &D[0][0]
        li      t1, 0               # i = 0
mt_row:
        bgeu    t1, a2, mt_done
        mv      t3, t4              # write pointer = &D[0][i]
        li      t2, 0               # j = 0
mt_col:
        bgeu    t2, a3, mt_next_row
        lw      t5, 0(a0)           # S[i][j] (sequential read)
        sw      t5, 0(t3)           # D[j][i]
        addi    a0, a0, 4           # next source element
        add     t3, t3, t0          # next row of D, same column
        addi    t2, t2, 1           # j++
        j       mt_col
mt_next_row:
        addi    t4, t4, 4           # next column of D: &D[0][i+1]
        addi    t1, t1, 1           # i++
        j       mt_row
mt_done:
        ret

# -----------------------------------------------------------------------------
# Demo: 2 x 3 -> 3 x 2.
#   S = | 1 2 3 |      D = | 1 4 |
#       | 4 5 6 |          | 2 5 |
#                          | 3 6 |
# After the run, s0..s5 hold D in row-major order: 1 4 2 5 3 6.
# -----------------------------------------------------------------------------
        .data
demo_src:
        .word   1, 2, 3
        .word   4, 5, 6
demo_dst:
        .space  24

        .text
_start:
        la      a0, demo_src
        la      a1, demo_dst
        li      a2, 2
        li      a3, 3
        call    matrix_transpose
        la      t0, demo_dst
        lw      s0, 0(t0)
        lw      s1, 4(t0)
        lw      s2, 8(t0)
        lw      s3, 12(t0)
        lw      s4, 16(t0)
        lw      s5, 20(t0)
        li      a7, 10
        ecall
