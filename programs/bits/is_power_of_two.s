# =============================================================================
#  is_power_of_two.s  -  test whether an unsigned word is a power of two
# =============================================================================
#
#  WHAT IT COMPUTES
#    Returns 1 if x = 2^k for some k in 0..31 (exactly one bit set), else 0.
#    x is read as an UNSIGNED 32-bit number: 0x80000000 = 2^31 is a power of
#    two (although as a signed int it is the most negative value), while
#    0 and 0xFFFFFFFF are not.
#
#  ALGORITHM  (the x & (x - 1) trick, branch-free)
#    Subtracting 1 from x flips the lowest set bit to 0 and all the zeros
#    below it to 1, leaving the higher bits unchanged:
#          x     = ....1 0 0 0
#          x - 1 = ....0 1 1 1
#    so  x & (x - 1)  is x with its lowest set bit removed. It is 0 exactly
#    when x had at most one bit set. The case x = 0 (no bit set; 0 - 1 wraps
#    to 0xFFFFFFFF and the AND is 0) must be excluded separately:
#        result = (x & (x - 1)) == 0  AND  x != 0
#    Both comparisons are done with seqz/snez (sltiu/sltu), which produce
#    0 or 1 without branching.
#
#  REGISTER CONVENTION
#    input : a0 = x (unsigned)
#    output: a0 = 1 if x is a power of two, else 0
#    uses  : t0-t1 (caller-saved); no stack
#
#  COURSE LINK
#    Positional binary representation: a power of two has a single 1 digit.
#    The trick relies on how a borrow propagates through the trailing zeros
#    during subtraction, the same chain as in a ripple-borrow subtractor.
# =============================================================================

        .text
        .globl  is_power_of_two

is_power_of_two:
        addi    t0, a0, -1          # x - 1 (wraps to 0xFFFFFFFF for x = 0)
        and     t0, t0, a0          # x with its lowest set bit cleared
        seqz    t0, t0              # 1 if at most one bit was set
        snez    t1, a0              # 1 if x != 0
        and     a0, t0, t1
        ret

# -----------------------------------------------------------------------------
#  Demo: 64 -> 1, 96 -> 0, 0 -> 0; prints "1 0 0".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 64
        call    is_power_of_two
        mv      s0, a0
        li      a0, 96
        call    is_power_of_two
        mv      s1, a0
        li      a0, 0
        call    is_power_of_two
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
