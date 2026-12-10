# =============================================================================
#  popcount.s  -  population count: number of 1 bits in a 32-bit word
# =============================================================================
#
#  WHAT IT COMPUTES
#    popcount(x) = number of bit positions i (0..31) where bit i of x is 1.
#    The result is between 0 and 32. The word is treated as a raw bit pattern,
#    so the signedness of x does not matter (popcount(-1) = 32).
#
#  TWO ALGORITHMS, TWO ROUTINES
#
#  1) popcount  -  "SWAR" (SIMD within a register), branch-free.
#     The register is viewed as many small counters that are added in
#     parallel, doubling their width at each step:
#       step 1: 16 fields of 2 bits. A 2-bit field holding bits (b1 b0) has
#               value 2*b1 + b0; subtracting b1 leaves b1 + b0, its own
#               popcount:   x - ((x >> 1) & 0x55555555)
#       step 2: 8 fields of 4 bits = sum of two neighbouring 2-bit counts
#               (x & 0x33333333) + ((x >> 2) & 0x33333333)
#       step 3: 4 fields of 8 bits. A count is at most 8 so it fits in 4 bits:
#               add first, mask once:   (x + (x >> 4)) & 0x0F0F0F0F
#       step 4: fold the four byte counts together with two shift-and-adds
#               (the usual trick multiplies by 0x01010101, but this machine
#               has no M extension) and keep the low 6 bits (max 32).
#     About 20 instructions, the same for every input value.
#
#  2) popcount_loop  -  Kernighan's loop.
#     x & (x - 1) clears the lowest set bit of x: subtracting 1 turns the
#     trailing "1 0 ... 0" into "0 1 ... 1", and the AND removes all of it.
#     Count how many times this can be done before x becomes 0. The loop runs
#     once per set bit, so it is fast for sparse words, slow for dense ones.
#
#  REGISTER CONVENTION (both routines)
#    input : a0 = x
#    output: a0 = number of bits set in x
#    uses  : t0-t1 (caller-saved); no stack
#
#  COURSE LINK
#    Bit manipulation with masks and shifts; step 1-3 are a tree of small
#    adders working side by side, the software image of a combinational
#    "ones counter" circuit built from full adders.
# =============================================================================

        .text
        .globl  popcount
        .globl  popcount_loop

popcount:
        li      t1, 0x55555555      # 0101...: low bit of every 2-bit field
        srli    t0, a0, 1
        and     t0, t0, t1          # t0 = high bit of every 2-bit field
        sub     a0, a0, t0          # each 2-bit field = its own popcount (0..2)

        li      t1, 0x33333333      # 0011...: low half of every 4-bit field
        srli    t0, a0, 2
        and     t0, t0, t1
        and     a0, a0, t1
        add     a0, a0, t0          # each 4-bit field = popcount (0..4)

        srli    t0, a0, 4
        add     a0, a0, t0          # low nibble of each byte = sum (0..8)
        li      t1, 0x0F0F0F0F
        and     a0, a0, t1          # each byte = popcount of that byte

        srli    t0, a0, 8
        add     a0, a0, t0          # byte 0 = b0+b1, byte 2 = b2+b3
        srli    t0, a0, 16
        add     a0, a0, t0          # byte 0 = b0+b1+b2+b3
        andi    a0, a0, 0x3F        # discard the partial sums above (max 32)
        ret

popcount_loop:
        li      t0, 0               # t0 = count
pcl_loop:
        beqz    a0, pcl_done
        addi    t1, a0, -1
        and     a0, a0, t1          # clear the lowest set bit
        addi    t0, t0, 1
        j       pcl_loop
pcl_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
#  Demo: popcount(0xF00F0001) = 9 with both routines; prints "9 9".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 0xF00F0001
        call    popcount
        mv      s0, a0
        li      a0, 0xF00F0001
        call    popcount_loop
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
