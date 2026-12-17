# =============================================================================
#  signed_overflow.s  -  32-bit addition with overflow and carry detection
# =============================================================================
#
#  WHAT IT COMPUTES
#    add_overflow(a, b) returns
#      a0 = a + b mod 2^32              (the bits any adder produces)
#      a1 = 1 if a + b overflows as a SIGNED (two's complement) addition,
#           i.e. the true sum is outside [-2^31, 2^31 - 1]; else 0
#      a2 = 1 if a + b produces a carry out of bit 31, i.e. overflows as an
#           UNSIGNED addition (true sum >= 2^32); else 0
#
#  WHY BOTH FLAGS
#    The same 32-bit adder serves signed and unsigned numbers; only the
#    interpretation of the result differs, and so does the meaning of
#    "the result is wrong":
#        0x7FFFFFFF + 1          signed overflow (2^31-1 + 1), no carry
#        0xFFFFFFFF + 1          carry (unsigned 2^32 - 1 + 1), but signed
#                                it is -1 + 1 = 0: no overflow
#        0x80000000 + 0x80000000 both (-2^31 + -2^31, and 2^31 + 2^31)
#    RISC-V has no flags register: software computes whichever flag it
#    needs with ordinary instructions, as below.
#
#  ALGORITHM
#    Signed overflow can only happen when both operands have the SAME sign
#    and the result has the OPPOSITE sign (two positives giving a negative,
#    or two negatives giving a non-negative). Operands of different signs
#    can never overflow: the sum lies between them.
#        bit 31 of (a ^ s)  =  1  iff  sign(a) != sign(s)
#        bit 31 of (b ^ s)  =  1  iff  sign(b) != sign(s)
#        overflow = bit 31 of ((a ^ s) & (b ^ s))
#    Equivalent to the textbook rule "carry into the sign bit XOR carry out
#    of the sign bit", which software cannot observe directly.
#
#    Unsigned carry: the true sum is >= 2^32 exactly when the wrapped sum is
#    smaller than an operand,   carry = (s <u a)   ->  one sltu.
#
#  REGISTER CONVENTION
#    input : a0 = a, a1 = b
#    output: a0 = a + b (mod 2^32), a1 = signed overflow flag,
#            a2 = unsigned carry flag
#    uses  : t0-t2 (caller-saved); no stack
#
#  COURSE LINK
#    Two's complement addition, the difference between carry and overflow,
#    and overflow detection logic on the sign bits of an n-bit adder.
# =============================================================================

        .text
        .globl  add_overflow

add_overflow:
        add     t0, a0, a1          # s = a + b (wraps modulo 2^32)
        xor     t1, a0, t0          # bit 31: sign(a) != sign(s)
        xor     t2, a1, t0          # bit 31: sign(b) != sign(s)
        and     t1, t1, t2          # bit 31: both differ from the result
        srli    t1, t1, 31          # overflow flag in bit 0
        sltu    a2, t0, a0          # carry: wrapped sum smaller than a
        mv      a1, t1
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
#  Demo: 0x7FFFFFFF + 1 -> sum -2147483648, overflow 1, carry 0
#        0xFFFFFFFF + 1 -> sum 0,           overflow 0, carry 1
#  Prints "-2147483648 1 0" then "0 0 1".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 0x7FFFFFFF
        li      a1, 1
        call    add_overflow
        mv      s0, a0
        mv      s1, a1
        mv      s2, a2
        li      a0, -1
        li      a1, 1
        call    add_overflow
        mv      s3, a0
        mv      s4, a1
        mv      s5, a2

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

        mv      a0, s3
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s4
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s5
        li      a7, 1
        ecall
        li      a0, '\n'
        li      a7, 11
        ecall

        li      a7, 10
        ecall
