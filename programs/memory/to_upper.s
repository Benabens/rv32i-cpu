# =============================================================================
# to_upper.s -- convert ASCII letters to upper case, in place
# =============================================================================
#
# What it computes
#   to_upper(a0 = &s[0])  ->  a0 = number of characters that were changed
#   Every byte 'a'..'z' (0x61..0x7A) of the NUL-terminated string s is
#   replaced by 'A'..'Z'; all other bytes (digits, punctuation, upper-case
#   letters, bytes >= 0x80) are left untouched.
#
# Algorithm
#   In ASCII, a lower-case letter and its upper-case form differ only by
#   bit 5 (value 0x20): 'a' = 0x61 = 0b0110_0001, 'A' = 0x41 = 0b0100_0001.
#   Clearing that bit (`andi c, c, 0xDF`) converts a letter -- but must only
#   be applied to letters, otherwise e.g. '{' (0x7B) would become '['.
#   The range test 'a' <= c <= 'z' is done with ONE unsigned comparison:
#       (c - 'a') <u 26
#   If c < 'a', c - 'a' wraps around to a huge unsigned number and the test
#   fails, so both bounds are checked by a single `bgeu`.
#   The byte is only written back when it actually changes.
#
# Register convention (leaf routine)
#   in : a0 = string address
#   out: a0 = number of converted letters; the string is modified in place
#   t0 = pointer, t1 = byte, t2 = c - 'a', t3 = constant 26, t4 = counter
#
# Course link
#   ASCII encoding as bit patterns, masking with logical immediates,
#   the "unsigned range check" trick, byte loads/stores.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# to_upper(a0 = s) -> a0 = number of letters converted
# -----------------------------------------------------------------------------
to_upper:
        mv      t0, a0              # pointer
        li      t3, 26              # size of the alphabet
        li      t4, 0               # conversion counter
tu_loop:
        lbu     t1, 0(t0)
        beqz    t1, tu_done         # end of string
        addi    t2, t1, -97         # c - 'a'
        bgeu    t2, t3, tu_next     # not in 'a'..'z' (one unsigned test)
        andi    t1, t1, 0xDF        # clear bit 5: lower -> upper case
        sb      t1, 0(t0)
        addi    t4, t4, 1
tu_next:
        addi    t0, t0, 1
        j       tu_loop
tu_done:
        mv      a0, t4
        ret

# -----------------------------------------------------------------------------
# Demo: prints "HELLO, CS-173 {RISC-V}!" ; a0 = 11 letters changed.
# -----------------------------------------------------------------------------
        .data
demo_str:
        .asciz  "Hello, cs-173 {risc-v}!"

        .text
_start:
        la      a0, demo_str
        call    to_upper
        mv      s0, a0              # number of converted letters
        la      a0, demo_str
        li      a7, 4
        ecall
        li      a7, 10
        ecall
