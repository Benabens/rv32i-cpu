# =============================================================================
# bubble_sort.s -- sort an array of signed words in place (ascending)
# =============================================================================
#
# What it computes
#   bubble_sort(a0 = &A[0], a1 = n)
#   Rearranges A[0..n-1] so that A[0] <= A[1] <= ... <= A[n-1] (signed order).
#   n = 0 and n = 1 are valid (nothing to do). Returns nothing in particular.
#
# Algorithm: bubble sort with early exit
#   One "pass" compares every adjacent pair (A[k], A[k+1]) of the unsorted
#   prefix and swaps them when they are out of order; after the pass the
#   largest element of the prefix has bubbled up to its final position, so
#   the next pass can stop one element earlier.
#   A flag records whether the pass swapped anything: if not, the array is
#   already sorted and the routine stops. A sorted input therefore costs a
#   single pass (n - 1 comparisons), a reverse-sorted one about n^2 / 2.
#   The comparison is SIGNED (`ble`): with `bleu`, negative numbers would be
#   sorted after the positive ones.
#
# Register convention (leaf routine)
#   in : a0 = base address (word aligned), a1 = n
#   out: A sorted in memory
#   t0 = end of the unsorted prefix (address of its last element),
#   t1 = pointer to A[k], t2 = A[k], t3 = A[k+1], t4 = "swapped" flag
#
# Course link
#   Nested loops built from conditional branches, an early-exit flag,
#   loads and stores with a constant offset (0(t1) and 4(t1) address two
#   neighbouring words from the same base register).
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# bubble_sort(a0 = base, a1 = n)
# -----------------------------------------------------------------------------
bubble_sort:
        li      t0, 2
        bltu    a1, t0, bs_done     # n < 2: already sorted
        slli    t0, a1, 2
        add     t0, a0, t0
        addi    t0, t0, -4          # t0 = &A[n-1], last element of the prefix
bs_pass:
        li      t4, 0               # swapped = false
        mv      t1, a0              # k = 0
bs_inner:
        bgeu    t1, t0, bs_end_pass # compared every pair (A[k], A[k+1])
        lw      t2, 0(t1)           # A[k]
        lw      t3, 4(t1)           # A[k+1]
        ble     t2, t3, bs_no_swap  # in order (signed comparison)
        sw      t3, 0(t1)           # swap
        sw      t2, 4(t1)
        li      t4, 1               # swapped = true
bs_no_swap:
        addi    t1, t1, 4
        j       bs_inner
bs_end_pass:
        beqz    t4, bs_done         # no swap in this pass: sorted
        addi    t0, t0, -4          # largest element is in place, shrink
        bltu    a0, t0, bs_pass     # at least two elements remain
bs_done:
        ret

# -----------------------------------------------------------------------------
# Demo: sort 8 values and print them separated by spaces:
#   -9 -1 0 2 3 3 17 2147483647
# -----------------------------------------------------------------------------
        .data
demo_array:
        .word   3, -1, 17, 0x7FFFFFFF, 0, -9, 3, 2

        .text
_start:
        la      a0, demo_array
        li      a1, 8
        call    bubble_sort
        la      s0, demo_array      # s0 = pointer, s1 = remaining count
        li      s1, 8
demo_print:
        beqz    s1, demo_exit
        lw      a0, 0(s0)
        li      a7, 1               # print integer
        ecall
        li      a0, 32              # print ' '
        li      a7, 11
        ecall
        addi    s0, s0, 4
        addi    s1, s1, -1
        j       demo_print
demo_exit:
        li      a7, 10
        ecall
