# =============================================================================
# sum_digits.s -- sum of the decimal digits of an unsigned number
# =============================================================================
#
# What it computes
#   sum_digits(a0 = x)  ->  a0 = sum of the decimal digits of x (x unsigned)
#   divu10(a0 = x)      ->  a0 = x / 10, a1 = x % 10        (helper)
#   Examples: 0 -> 0, 1234 -> 10, 4294967295 (0xFFFFFFFF) -> 4+2+9+4+9+6+7+2+9+5 = 57.
#
# Algorithm
#   Repeatedly split x into (x / 10, x % 10): the remainder is the last
#   decimal digit, the quotient is what remains. Accumulate the remainders
#   until the quotient is 0.
#
#   Base RV32I has no divide instruction, so divu10 implements binary long
#   division (restoring division), the same procedure as division by hand,
#   one bit of the dividend per step, from the most significant bit down:
#       rem = 0, quo = 0
#       repeat 32 times:
#           rem = (rem << 1) | next bit of x     (bring down one bit)
#           quo = quo << 1
#           if rem >= 10: rem -= 10, quo |= 1    (the divisor "goes in")
#   After 32 steps quo = x / 10 and rem = x % 10 exactly, for every 32-bit x.
#   "next bit of x" is obtained by reading bit 31 (srli 31) and then
#   shifting x left, so the bits come out in order.
#
# Calling structure
#   sum_digits is NON-LEAF (it calls divu10 in a loop). The running sum must
#   survive each call, so it lives in s0; ra and s0 are saved in a 16-byte
#   frame:  12(sp) = ra,  8(sp) = s0.
#   The current quotient does not need saving: it is exactly what divu10
#   returns in a0, which is the argument of the next call.
#   divu10 is a leaf that only uses t-registers.
#
# Register convention
#   sum_digits: in a0 = x, out a0 = digit sum; saves ra, s0
#   divu10    : in a0 = x, out a0 = quotient, a1 = remainder; uses t0-t4
#
# Course link
#   Binary division as a shift/compare/subtract sequential algorithm (the
#   datapath of a hardware divider), non-leaf procedures and the calling
#   convention, returning two values (a0, a1).
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# sum_digits(a0 = x) -> a0 = sum of decimal digits
# -----------------------------------------------------------------------------
sum_digits:
        addi    sp, sp, -16
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        li      s0, 0               # running sum
sd_loop:
        beqz    a0, sd_done         # no digits left
        call    divu10              # a0 = x / 10, a1 = last digit
        add     s0, s0, a1
        j       sd_loop             # continue with the quotient
sd_done:
        mv      a0, s0
        lw      s0, 8(sp)
        lw      ra, 12(sp)
        addi    sp, sp, 16
        ret

# -----------------------------------------------------------------------------
# divu10(a0 = x) -> a0 = x / 10, a1 = x % 10   (restoring division, leaf)
# -----------------------------------------------------------------------------
divu10:
        li      t0, 0               # remainder
        li      t1, 0               # quotient
        li      t2, 32              # bit counter
        li      t3, 10              # divisor
dv_loop:
        srli    t4, a0, 31          # next bit of the dividend (MSB first)
        slli    a0, a0, 1
        slli    t0, t0, 1
        or      t0, t0, t4          # bring the bit down into the remainder
        slli    t1, t1, 1           # make room for the next quotient bit
        bltu    t0, t3, dv_next     # remainder < 10: quotient bit is 0
        sub     t0, t0, t3          # subtract the divisor
        ori     t1, t1, 1           # quotient bit is 1
dv_next:
        addi    t2, t2, -1
        bnez    t2, dv_loop
        mv      a0, t1
        mv      a1, t0
        ret

# -----------------------------------------------------------------------------
# Demo: digit sum of 2026 (= 10) and of 0xFFFFFFFF (= 57).
# -----------------------------------------------------------------------------
        .text
_start:
        li      a0, 2026
        call    sum_digits
        mv      s0, a0              # 10
        li      a0, -1              # 0xFFFFFFFF = 4294967295
        call    sum_digits
        mv      s1, a0              # 57
        li      a7, 1
        ecall
        li      a7, 10
        ecall
