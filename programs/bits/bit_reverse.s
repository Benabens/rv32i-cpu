# =============================================================================
#  bit_reverse.s  -  reverse the order of the 32 bits of a word
# =============================================================================
#
#  WHAT IT COMPUTES
#    bit i of the result = bit (31 - i) of the input, for i = 0..31.
#    Example: 0x00000001 -> 0x80000000, 0x0000000F -> 0xF0000000.
#
#  ALGORITHM  (divide and conquer, branch-free)
#    Reversing 32 bits = swapping the two 16-bit halves, then reversing each
#    half. Unrolling that recursion gives five stages that each swap
#    neighbouring blocks of equal size, all blocks at once, using a mask that
#    selects every other block:
#        stage  block   mask           operation
#          1    1 bit   0x55555555     swap adjacent bits
#          2    2 bits  0x33333333     swap adjacent pairs
#          3    4 bits  0x0F0F0F0F     swap adjacent nibbles
#          4    8 bits  0x00FF00FF     swap adjacent bytes
#          5   16 bits  (none)         swap the halves = rotate by 16
#    One stage is   x = ((x >> k) & m) | ((x & m) << k).
#    The order of the stages does not matter (they commute); after all five,
#    every bit has moved by the right amount: bit i ends at 31 - i because
#    31 - i = i XOR 31, and stage j flips bit j-1 of the position index.
#    Cost: 5 stages, about 25 instructions, no loop. A naive loop would need
#    32 iterations of shift / test / insert.
#
#  REGISTER CONVENTION
#    input : a0 = x
#    output: a0 = x with its bit order reversed
#    uses  : t0-t2 (caller-saved); no stack
#
#  COURSE LINK
#    Bit manipulation and masks. In hardware this function costs nothing:
#    it is just a crossing of wires. In software on a machine without a
#    "reverse" instruction, it takes this sequence of shift/AND/OR stages,
#    the same structure as a logarithmic shifter (barrel shifter) network.
# =============================================================================

        .text
        .globl  bit_reverse

bit_reverse:
        # stage 1: swap adjacent bits
        li      t2, 0x55555555
        srli    t0, a0, 1
        and     t0, t0, t2          # odd bits moved to even positions
        and     t1, a0, t2
        slli    t1, t1, 1           # even bits moved to odd positions
        or      a0, t0, t1

        # stage 2: swap adjacent 2-bit pairs
        li      t2, 0x33333333
        srli    t0, a0, 2
        and     t0, t0, t2
        and     t1, a0, t2
        slli    t1, t1, 2
        or      a0, t0, t1

        # stage 3: swap adjacent nibbles
        li      t2, 0x0F0F0F0F
        srli    t0, a0, 4
        and     t0, t0, t2
        and     t1, a0, t2
        slli    t1, t1, 4
        or      a0, t0, t1

        # stage 4: swap adjacent bytes
        li      t2, 0x00FF00FF
        srli    t0, a0, 8
        and     t0, t0, t2
        and     t1, a0, t2
        slli    t1, t1, 8
        or      a0, t0, t1

        # stage 5: swap the 16-bit halves (shifts discard the other half)
        srli    t0, a0, 16
        slli    t1, a0, 16
        or      a0, t0, t1
        ret

# -----------------------------------------------------------------------------
#  Demo: bit_reverse(0x00000001) = 0x80000000 (printed as -2147483648) and
#        bit_reverse(0x0000000F) = 0xF0000000 (printed as -268435456).
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 1
        call    bit_reverse
        mv      s0, a0
        li      a0, 0x0000000F
        call    bit_reverse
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
