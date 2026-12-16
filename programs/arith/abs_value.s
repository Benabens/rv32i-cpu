# =============================================================================
#  abs_value.s  -  absolute value of a signed 32-bit integer, branch-free
# =============================================================================
#
#  WHAT IT COMPUTES
#    |x| for a two's complement 32-bit integer x.
#    Special case: |-2^31| = 2^31 does not fit in a signed 32-bit integer.
#    The routine returns 0x80000000, which is the correct value 2^31 when the
#    result is read as UNSIGNED, and -2^31 when read as signed. This is the
#    usual wrap-around behaviour of two's complement (abs(INT_MIN) in C is
#    undefined behaviour for exactly this reason).
#
#  ALGORITHM  (no branch, no sub)
#    In two's complement, -x = ~x + 1 (invert all bits, add one). Build a
#    mask from the sign bit with an ARITHMETIC right shift:
#        m = x >> 31  (sra)   ->  m = 0x00000000 if x >= 0
#                                 m = 0xFFFFFFFF if x <  0
#    Then
#        x ^ m       = x  if x >= 0,   ~x if x < 0     (XOR with 1s inverts)
#        m & 1       = 0  if x >= 0,    1 if x < 0
#        (x ^ m) + (m & 1)  =  x  or  ~x + 1 = -x
#    The arithmetic shift is essential: a logical shift (srl) would give
#    m = 1 instead of all ones and the XOR would only flip bit 0.
#    Four instructions, constant time, no branch to mispredict.
#
#  REGISTER CONVENTION
#    input : a0 = x (signed)
#    output: a0 = |x| (0x80000000 for x = -2^31, see above)
#    uses  : t0 (caller-saved); no stack
#
#  COURSE LINK
#    Two's complement negation (invert and add one), sign extension by
#    arithmetic shift, and the asymmetric range [-2^31, 2^31 - 1] of an
#    n-bit two's complement number.
# =============================================================================

        .text
        .globl  abs_value

abs_value:
        srai    t0, a0, 31          # m = 0 (x >= 0) or -1 (x < 0)
        xor     a0, a0, t0          # x, or ~x when negative
        andi    t0, t0, 1           # 0, or 1 when negative
        add     a0, a0, t0          # x, or ~x + 1 = -x
        ret

# -----------------------------------------------------------------------------
#  Demo: |-1234| = 1234, |56| = 56, |-2^31| wraps to -2^31;
#        prints "1234 56 -2147483648".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, -1234
        call    abs_value
        mv      s0, a0
        li      a0, 56
        call    abs_value
        mv      s1, a0
        li      a0, 0x80000000
        call    abs_value
        mv      s2, a0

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
