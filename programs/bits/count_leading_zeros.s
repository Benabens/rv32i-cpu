# =============================================================================
#  count_leading_zeros.s  -  number of 0 bits above the highest 1 bit
# =============================================================================
#
#  WHAT IT COMPUTES
#    clz(x) = number of consecutive 0 bits starting from bit 31 downwards.
#        clz(0x80000000) = 0,  clz(1) = 31,  clz(0x00010000) = 15
#    By convention clz(0) = 32 (same as the RISC-V Zbb "clz" instruction).
#    For x != 0, 31 - clz(x) = floor(log2(x)), the position of the leading 1.
#
#  ALGORITHM  (binary search, branch-free)
#    Ask "are the top 16 bits all zero?". If yes, there are at least 16
#    leading zeros: add 16 to the count and shift x left by 16 so that the
#    remaining question is again about the top of the register. Then ask the
#    same about the top 8, 4, 2 and 1 bits. After the five steps, if x is
#    still 0 the input was 0 and one more zero is counted (31 + 1 = 32).
#
#    "Top k bits are zero" is the unsigned comparison  x < 2^(32-k),  which
#    sltu turns into 0 or 1. Shifting that bit left by log2(k) gives either
#    k or 0, used both as the shift amount and as the increment, so there is
#    no branch at all: every input runs the same straight-line sequence.
#
#  REGISTER CONVENTION
#    input : a0 = x
#    output: a0 = clz(x), between 0 and 32
#    uses  : t0, t1, t6 (caller-saved); no stack
#
#  COURSE LINK
#    Unsigned binary magnitude comparison, and the hardware "leading zero
#    counter" / priority encoder used to normalise numbers (floating point,
#    fixed point scaling): the five stages mirror a logarithmic shifter.
# =============================================================================

        .text
        .globl  clz

clz:
        li      t6, 0               # t6 = running count

        li      t1, 0x00010000      # top 16 bits zero  <=>  x < 2^16
        sltu    t0, a0, t1
        slli    t0, t0, 4           # 16 or 0
        sll     a0, a0, t0
        add     t6, t6, t0

        li      t1, 0x01000000      # top 8 bits zero   <=>  x < 2^24
        sltu    t0, a0, t1
        slli    t0, t0, 3           # 8 or 0
        sll     a0, a0, t0
        add     t6, t6, t0

        li      t1, 0x10000000      # top 4 bits zero   <=>  x < 2^28
        sltu    t0, a0, t1
        slli    t0, t0, 2           # 4 or 0
        sll     a0, a0, t0
        add     t6, t6, t0

        li      t1, 0x40000000      # top 2 bits zero   <=>  x < 2^30
        sltu    t0, a0, t1
        slli    t0, t0, 1           # 2 or 0
        sll     a0, a0, t0
        add     t6, t6, t0

        li      t1, 0x80000000      # top bit zero      <=>  x < 2^31
        sltu    t0, a0, t1          # 1 or 0
        sll     a0, a0, t0
        add     t6, t6, t0

        seqz    t0, a0              # still zero: input was 0, count 32
        add     a0, t6, t0
        ret

# -----------------------------------------------------------------------------
#  Demo: clz(1) = 31, clz(0x00F00000) = 8, clz(0) = 32; prints "31 8 32".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 1
        call    clz
        mv      s0, a0
        li      a0, 0x00F00000
        call    clz
        mv      s1, a0
        li      a0, 0
        call    clz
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
