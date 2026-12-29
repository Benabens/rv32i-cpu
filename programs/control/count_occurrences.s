# =============================================================================
# count_occurrences.s -- how many times a byte appears in a C string
# =============================================================================
#
# What it computes
#   count_occurrences(a0 = &s[0], a1 = c)  ->  a0 = number of i with s[i] == c
#   Only the bytes before the NUL terminator are examined. Only the low 8 bits
#   of a1 are significant (a1 = 0x141 searches for 'A'). Searching for the
#   NUL byte itself returns 0: the terminator is not part of the string.
#
# Algorithm
#   One pass over the string. The loop has two exits/branches per byte:
#   the end-of-string test and the equality test. Because `lbu` zero-extends
#   the loaded byte to 32 bits, the key must be reduced to 8 bits too
#   (`andi a1, a1, 0xFF`), otherwise a key such as 0x141 or a sign-extended
#   0xFFFFFFE9 would never compare equal to the byte 0x41 / 0xE9.
#
# Register convention (leaf routine)
#   in : a0 = string address, a1 = byte to count
#   out: a0 = count
#   t0 = counter, t1 = current byte
#
# Course link
#   Control flow: a while-loop with an inner if, written with conditional
#   branches; data width (8-bit memory values vs 32-bit registers).
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# count_occurrences(a0 = s, a1 = c) -> a0 = count
# -----------------------------------------------------------------------------
count_occurrences:
        andi    a1, a1, 0xFF        # compare on 8 bits, like the loaded bytes
        li      t0, 0               # count = 0
co_loop:
        lbu     t1, 0(a0)
        beqz    t1, co_done         # terminator reached
        bne     t1, a1, co_next
        addi    t0, t0, 1           # match
co_next:
        addi    a0, a0, 1
        j       co_loop
co_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
# Demo: count 's' in the sample sentence (expected 8) and print it.
# -----------------------------------------------------------------------------
        .data
demo_str:
        .asciz  "she sells sea shells by the sea shore"

        .text
_start:
        la      a0, demo_str
        li      a1, 's'
        call    count_occurrences
        mv      s0, a0
        li      a7, 1
        ecall
        li      a7, 10
        ecall
