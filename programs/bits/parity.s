# =============================================================================
#  parity.s  -  parity of a 32-bit word (1 if the number of 1 bits is odd)
# =============================================================================
#
#  WHAT IT COMPUTES
#    parity(x) = (b31 XOR b30 XOR ... XOR b0), i.e. 1 if x has an odd number
#    of bits set, 0 if even. parity(0) = 0, parity(-1) = 0 (32 ones).
#
#  ALGORITHM  (XOR folding, branch-free)
#    XOR is associative and commutative, so the 32-input XOR can be computed
#    as a balanced tree. Folding the upper half onto the lower half,
#        x ^= x >> 16
#    leaves in bits 15..0 a 16-bit word with the same parity as the original
#    (each bit i now holds b_i ^ b_(i+16)). Repeating with 8, 4, 2, 1 shrinks
#    the problem to bit 0, which is the answer. Bits above the "live" zone
#    contain garbage and are masked off at the end.
#    5 shift/XOR pairs + 1 AND = 11 instructions, independent of the input.
#
#  REGISTER CONVENTION
#    input : a0 = x
#    output: a0 = parity of x (0 or 1)
#    uses  : t0 (caller-saved); no stack
#
#  COURSE LINK
#    The software version of a parity generator: a tree of XOR gates of depth
#    log2(32) = 5, exactly the circuit used to compute the parity bit that
#    detects single-bit errors in memories and serial links.
# =============================================================================

        .text
        .globl  parity

parity:
        srli    t0, a0, 16
        xor     a0, a0, t0          # bits 15..0 carry the parity of 32 bits
        srli    t0, a0, 8
        xor     a0, a0, t0          # bits  7..0 carry it
        srli    t0, a0, 4
        xor     a0, a0, t0          # bits  3..0
        srli    t0, a0, 2
        xor     a0, a0, t0          # bits  1..0
        srli    t0, a0, 1
        xor     a0, a0, t0          # bit 0
        andi    a0, a0, 1           # drop the garbage in bits 31..1
        ret

# -----------------------------------------------------------------------------
#  Demo: parity(0b1011) = 1, parity(0xFFFFFFFF) = 0; prints "1 0".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 0b1011
        call    parity
        mv      s0, a0
        li      a0, -1
        call    parity
        mv      s1, a0

        mv      a0, s0
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s1
        li      a7, 1
        ecall
        li      a0, '\n'
        li      a7, 11
        ecall

        li      a7, 10
        ecall
