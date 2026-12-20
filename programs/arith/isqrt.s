# =============================================================================
#  isqrt.s  -  integer square root (floor) of an unsigned 32-bit value
# =============================================================================
#
#  WHAT IT COMPUTES
#    isqrt(n) = floor(sqrt(n)) for unsigned 32-bit n: the largest r with
#    r*r <= n. The result fits in 16 bits (isqrt(0xFFFFFFFF) = 65535).
#
#  ALGORITHM  (digit-by-digit, base 2: no multiply, no divide)
#    This is the binary version of the schoolbook square-root method. The
#    root is built one bit at a time, from the most significant down, using
#    the identity  (r + 2^k)^2 = r^2 + 2^(k+1) * r + 2^(2k).
#    Variables:
#        rem  = n minus the square of the root bits found so far
#        res  = the root found so far, kept pre-scaled by 2^k
#        bit  = 2^(2k), a power of four
#    Start with bit = the largest power of four <= n (begin at 2^30 and
#    divide by 4 while it exceeds n). Then for each k:
#        if rem >= res + bit:       (adding 2^k to the root keeps r^2 <= n)
#            rem = rem - (res + bit)
#            res = res / 2 + bit    (append a 1 bit)
#        else:
#            res = res / 2          (append a 0 bit)
#        bit = bit / 4
#    After the last step (bit = 1) res is the root and rem = n - res^2.
#    At most 16 iterations of a few shifts, adds and one comparison. All
#    quantities stay below 2^32, so plain unsigned 32-bit arithmetic is
#    enough (comparisons use bltu / bleu).
#
#  REGISTER CONVENTION
#    input : a0 = n (unsigned)
#    output: a0 = floor(sqrt(n))
#    uses  : t0-t2 (caller-saved); no stack
#
#  COURSE LINK
#    Positional number systems: the same digit-by-digit procedure works in
#    any base, and base 2 reduces "choose the next digit" to a single
#    compare-and-subtract, as in restoring division (see divide.s).
#    Unsigned comparisons in RISC-V.
# =============================================================================

        .text
        .globl  isqrt

isqrt:
        li      t0, 0               # t0 = res
        li      t1, 0x40000000      # t1 = bit = 4^15, largest power of 4
isq_align:
        bleu    t1, a0, isq_loop    # bit <= n: start here
        srli    t1, t1, 2
        bnez    t1, isq_align       # (bit reaches 0 only when n = 0)
isq_loop:
        beqz    t1, isq_done
        add     t2, t0, t1          # res + bit
        srli    t0, t0, 1           # res / 2 (common to both branches)
        bltu    a0, t2, isq_next    # rem < res + bit: next root bit is 0
        sub     a0, a0, t2          # rem -= res + bit
        add     t0, t0, t1          # next root bit is 1
isq_next:
        srli    t1, t1, 2           # bit / 4
        j       isq_loop
isq_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
#  Demo: isqrt(1000000) = 1000, isqrt(99) = 9, isqrt(0xFFFFFFFF) = 65535;
#        prints "1000 9 65535".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 1000000
        call    isqrt
        mv      s0, a0
        li      a0, 99
        call    isqrt
        mv      s1, a0
        li      a0, 0xFFFFFFFF
        call    isqrt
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
