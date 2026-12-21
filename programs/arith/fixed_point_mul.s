# =============================================================================
#  fixed_point_mul.s  -  signed Q16.16 fixed-point multiplication
# =============================================================================
#
#  THE Q16.16 FORMAT
#    A 32-bit two's complement word X represents the real number X / 2^16:
#    16 integer bits (including the sign) and 16 fractional bits.
#        0x00010000 =  1.0        0x00018000 =  1.5
#        0xFFFF0000 = -1.0        0x00000001 =  2^-16 (the resolution)
#    Range: [-32768, 32768 - 2^-16].
#
#  WHAT IT COMPUTES
#    fxmul(A, B) for Q16.16 words A, B (real values x = A/2^16, y = B/2^16):
#      a0 = the Q16.16 word nearest BELOW x*y, i.e.  floor(A*B / 2^16),
#           reduced modulo 2^32 if it does not fit
#      a1 = 1 if the exact result x*y is outside the Q16.16 range (the value
#           in a0 has wrapped around), else 0
#
#  WHY A 64-BIT PRODUCT IS NEEDED
#    (A/2^16)*(B/2^16) = (A*B)/2^32, so the product in Q16.16 is A*B / 2^16:
#    the full 64-bit product shifted right by 16, i.e. its bits 47..16.
#    The low 32 bits of A*B alone (what multiply.s computes) lose the
#    integer part. Without the M extension, the 64-bit product is built by
#    shift-and-add on a register pair, with the carry between the two words
#    recovered by sltu (as in add64.s).
#
#  SIGNED PRODUCT FROM AN UNSIGNED ONE
#    The loop multiplies the raw 32-bit patterns as UNSIGNED numbers. A
#    negative A is stored as A + 2^32, so
#        (A + 2^32)(B) = A*B + 2^32*B
#    i.e. the unsigned product is too large by B in its high word whenever
#    A < 0 (and symmetrically by A whenever B < 0; the 2^64 cross term
#    vanishes modulo 2^64). The correction is therefore
#        high_signed = high_unsigned - (A < 0 ? B : 0) - (B < 0 ? A : 0)
#    with the masks (A >> 31) and (B >> 31) from arithmetic shifts, no branch.
#
#  ROUNDING: TRUNCATION TOWARD MINUS INFINITY
#    Dropping the 16 low bits of a two's complement number is an arithmetic
#    right shift, which rounds toward minus infinity (floor), NOT toward zero:
#        1.5 * 2^-16      (exact 1.5 LSB)  ->  1 LSB
#       -1.5 * 2^-16      (exact -1.5 LSB) -> -2 LSB
#    The error is in [0, 2^-16): the result is never larger than the exact
#    product, and is exact whenever the product is representable.
#    Round-to-nearest would add 2^15 (half an LSB of the result) to the
#    64-bit product before the shift; it is not done here so that the
#    behaviour is the simplest one to state and to test.
#
#  OVERFLOW DETECTION
#    The result fits iff bits 63..47 of the signed 64-bit product are all
#    equal (all copies of the new sign bit 47). In the high word H these are
#    bits 31..15, so: fits  <=>  (H >> 15) == (H >> 31)  (arithmetic shifts).
#
#  REGISTER CONVENTION
#    input : a0 = A, a1 = B (Q16.16, signed)
#    output: a0 = floor(A*B / 2^16) mod 2^32 (Q16.16), a1 = overflow flag
#    uses  : t0-t6 (caller-saved); no stack
#
#  COURSE LINK
#    Fixed-point number systems (binary point position, resolution, range,
#    truncation error), two's complement multiplication, and multi-word
#    arithmetic with an explicit carry.
# =============================================================================

        .text
        .globl  fxmul

fxmul:
        # ---- 1. unsigned 32x32 -> 64 product, shift-and-add --------------
        mv      t0, a0              # t1:t0 = multiplicand (64-bit), shifted left
        li      t1, 0
        mv      t2, a1              # t2 = multiplier, shifted right
        li      t3, 0               # t4:t3 = 64-bit product accumulator
        li      t4, 0
fx_loop:
        beqz    t2, fx_signfix
        andi    t5, t2, 1
        beqz    t5, fx_shift
        add     t3, t3, t0          # 64-bit add: low words
        sltu    t5, t3, t0          # carry out of the low word
        add     t4, t4, t1          # high words
        add     t4, t4, t5          # plus carry
fx_shift:
        srli    t5, t0, 31          # bit moving from low to high word
        slli    t1, t1, 1
        or      t1, t1, t5
        slli    t0, t0, 1           # multiplicand *= 2 (64-bit)
        srli    t2, t2, 1           # next multiplier bit
        j       fx_loop

        # ---- 2. turn the unsigned product into the signed one -------------
fx_signfix:
        srai    t5, a0, 31          # all ones if A < 0
        and     t5, t5, a1
        sub     t4, t4, t5          # high -= B   if A < 0
        srai    t5, a1, 31          # all ones if B < 0
        and     t5, t5, a0
        sub     t4, t4, t5          # high -= A   if B < 0

        # ---- 3. result = bits 47..16 of the 64-bit product ----------------
        srli    t3, t3, 16          # bits 31..16 of the low word
        slli    t5, t4, 16          # bits 15..0 of the high word, moved up
        or      a0, t3, t5

        # ---- 4. overflow: bits 63..47 must all be equal -------------------
        srai    t5, t4, 15
        srai    t6, t4, 31
        xor     t5, t5, t6
        snez    a1, t5
        ret

# -----------------------------------------------------------------------------
#  Demo: 1.5 * 2.25 = 3.375  -> 0x00036000 (221184)
#        -1.5 * 2.0 = -3.0   -> 0xFFFD0000 (-196608)
#        200.0 * 200.0 = 40000 does not fit -> overflow flag 1
#  Prints "221184 -196608 1".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 0x00018000      # 1.5
        li      a1, 0x00024000      # 2.25
        call    fxmul
        mv      s0, a0
        li      a0, 0xFFFE8000      # -1.5
        li      a1, 0x00020000      # 2.0
        call    fxmul
        mv      s1, a0
        li      a0, 0x00C80000      # 200.0
        li      a1, 0x00C80000      # 200.0
        call    fxmul
        mv      s2, a1

        mv      a0, s0
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s1
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s2
        li      a7, 1
        ecall
        li      a0, '\n'
        li      a7, 11
        ecall

        li      a7, 10
        ecall
