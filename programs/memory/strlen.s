# =============================================================================
# strlen.s -- length of a NUL-terminated string
# =============================================================================
#
# What it computes
#   strlen(a0 = &s[0])  ->  a0 = number of bytes before the first 0 byte
#   The empty string "" (a single NUL byte) has length 0.
#
# Algorithm
#   A C string has no stored length: its end is marked by the byte 0x00.
#   The routine walks a pointer p forward with `lbu` until it reads 0, then
#   returns p - s. Computing the length as a pointer difference at the end
#   avoids maintaining a separate counter in the loop.
#   `lbu` is used rather than `lb`: characters >= 0x80 (e.g. UTF-8 bytes)
#   would be sign-extended to negative values by `lb`; that would still work
#   for a test against zero, but `lbu` states the intent (bytes are unsigned
#   character codes).
#
# Register convention (leaf routine)
#   in : a0 = address of the string (any alignment: bytes have no alignment
#        constraint)
#   out: a0 = length
#   t0 = moving pointer, t1 = current byte
#
# Course link
#   Byte loads, zero vs sign extension, sentinel-terminated data structures,
#   loop with the test at the top.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# strlen(a0 = s) -> a0 = length
# -----------------------------------------------------------------------------
strlen:
        mv      t0, a0              # p = s
sl_loop:
        lbu     t1, 0(t0)           # *p
        beqz    t1, sl_done         # NUL terminator found
        addi    t0, t0, 1           # p++
        j       sl_loop
sl_done:
        sub     a0, t0, a0          # length = p - s
        ret

# -----------------------------------------------------------------------------
# Demo: expected a0 = 31.
# -----------------------------------------------------------------------------
        .data
demo_str:
        .asciz  "Fundamentals of Digital Systems"

        .text
_start:
        la      a0, demo_str
        call    strlen
        mv      s0, a0
        li      a7, 1
        ecall
        li      a7, 10
        ecall
