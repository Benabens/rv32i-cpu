# =============================================================================
# strrev.s -- reverse a NUL-terminated string in place
# =============================================================================
#
# What it computes
#   strrev(a0 = &s[0])  ->  a0 = s (unchanged), the string reversed in place
#   "abc" becomes "cba". The NUL terminator stays where it is; "" and
#   one-character strings are left unchanged. Nothing past the NUL is touched.
#
# Algorithm: two pointers
#   1. Find the terminator with a forward scan; `right` = address of the last
#      character (terminator - 1).
#   2. `left` starts at s. While left < right: swap *left and *right, then
#      move both pointers towards the middle.
#   For an odd length the middle character is never swapped (left == right),
#   for an even length the pointers cross. For the empty string right =
#   s - 1 < left, so the loop does not execute at all. The pointer
#   comparison is unsigned (`bgeu`) since addresses are unsigned.
#
# Register convention (leaf routine)
#   in : a0 = string address
#   out: a0 = same address; the bytes are reversed in memory
#   t0 = left, t1 = right, t2 / t3 = the two bytes being swapped
#
# Course link
#   Byte loads and stores (lbu / sb), in-place modification of memory,
#   pointer arithmetic and loop termination on a pointer comparison.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# strrev(a0 = s) -> a0 = s
# -----------------------------------------------------------------------------
strrev:
        mv      t1, a0              # scan for the end of the string
sr_find:
        lbu     t2, 0(t1)
        beqz    t2, sr_found
        addi    t1, t1, 1
        j       sr_find
sr_found:
        addi    t1, t1, -1          # right = last character (s - 1 if empty)
        mv      t0, a0              # left = first character
sr_swap:
        bgeu    t0, t1, sr_done     # pointers met or crossed
        lbu     t2, 0(t0)
        lbu     t3, 0(t1)
        sb      t3, 0(t0)
        sb      t2, 0(t1)
        addi    t0, t0, 1
        addi    t1, t1, -1
        j       sr_swap
sr_done:
        ret

# -----------------------------------------------------------------------------
# Demo: prints "V-CSIR ?stressed desserts" (the sample read backwards).
# -----------------------------------------------------------------------------
        .data
demo_str:
        .asciz  "stressed desserts? RISC-V"

        .text
_start:
        la      a0, demo_str
        call    strrev
        li      a7, 4               # print the reversed string
        ecall
        li      a7, 10
        ecall
