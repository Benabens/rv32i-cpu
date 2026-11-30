# =============================================================================
# binary_search.s -- find a key in a sorted array of signed words
# =============================================================================
#
# What it computes
#   binary_search(a0 = &A[0], a1 = n, a2 = key)
#     -> a0 = index of the FIRST occurrence of key in A, or -1 if absent
#   A must be sorted in ascending signed order. n = 0 returns -1.
#
# Algorithm: lower-bound binary search
#   The routine maintains a half-open interval [lo, hi) with the invariant
#       A[0..lo-1] < key   and   A[hi..n-1] >= key.
#   Each step looks at mid = (lo + hi) / 2 (a right shift by 1):
#       A[mid] <  key  ->  lo = mid + 1
#       A[mid] >= key  ->  hi = mid
#   The interval halves at each iteration, so at most ceil(log2(n+1))
#   iterations are needed. When lo == hi, lo is the first position whose
#   element is >= key; the key is present iff lo < n and A[lo] == key.
#   Searching for the lower bound (instead of stopping at the first match)
#   makes the result unique when the array contains duplicates.
#   lo + hi cannot overflow: n is a word count, far below 2^31.
#   The address of A[mid] is base + (mid << 2): an index scaled by a shift.
#
# Register convention (leaf routine)
#   in : a0 = base, a1 = n, a2 = key
#   out: a0 = index or -1
#   t0 = lo, t1 = hi, t2 = mid, t3 = &A[mid], t4 = A[mid]
#
# Course link
#   Branches implementing a logarithmic search loop, signed comparison
#   (`blt`), computing an element address from an index with slli + add.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# binary_search(a0 = base, a1 = n, a2 = key) -> a0 = index or -1
# -----------------------------------------------------------------------------
binary_search:
        li      t0, 0               # lo = 0
        mv      t1, a1              # hi = n
bsr_loop:
        bgeu    t0, t1, bsr_check   # empty interval
        add     t2, t0, t1
        srli    t2, t2, 1           # mid = (lo + hi) / 2
        slli    t3, t2, 2
        add     t3, a0, t3          # &A[mid]
        lw      t4, 0(t3)
        bge     t4, a2, bsr_left    # A[mid] >= key: answer is in [lo, mid]
        addi    t0, t2, 1           # A[mid] <  key: answer is in [mid+1, hi)
        j       bsr_loop
bsr_left:
        mv      t1, t2              # hi = mid
        j       bsr_loop
bsr_check:
        bgeu    t0, a1, bsr_absent  # lo == n: every element is < key
        slli    t3, t0, 2
        add     t3, a0, t3
        lw      t4, 0(t3)           # A[lo], the first element >= key
        bne     t4, a2, bsr_absent
        mv      a0, t0              # found: first occurrence
        ret
bsr_absent:
        li      a0, -1
        ret

# -----------------------------------------------------------------------------
# Demo: look for 23 (expected index 5) and for 4 (absent, -1).
# -----------------------------------------------------------------------------
        .data
demo_array:
        .word   -40, -7, 0, 3, 8, 23, 23, 51, 99

        .text
_start:
        la      a0, demo_array
        li      a1, 9
        li      a2, 23
        call    binary_search
        mv      s0, a0              # 5
        la      a0, demo_array
        li      a1, 9
        li      a2, 4
        call    binary_search
        mv      s1, a0              # -1
        li      a7, 10
        ecall
