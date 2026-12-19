# =============================================================================
#  gcd.s  -  greatest common divisor by Euclid's algorithm, without division
# =============================================================================
#
#  WHAT IT COMPUTES
#    gcd(a, b) for unsigned 32-bit a and b: the largest integer dividing both.
#    Conventions: gcd(a, 0) = a, gcd(0, b) = b, gcd(0, 0) = 0.
#
#  ALGORITHM
#    Euclid:  gcd(a, b) = gcd(b, a mod b),  gcd(a, 0) = a.
#    Every common divisor of a and b divides a - q*b = a mod b, and
#    conversely, so the pair keeps the same divisors while shrinking.
#
#    The remainder comes from a helper routine, urem, since RV32I has no
#    remu instruction. Rather than a full 32-step division, urem uses the
#    "aligned subtraction" form of long division:
#        t = d shifted left as far as possible while t <= n
#        while t >= d:
#            if n >= t: n = n - t
#            t = t >> 1
#    Its cost is proportional to the bit-length difference between n and d,
#    which is what makes Euclid efficient: the remainders shrink quickly
#    (by Lame's theorem at most ~46 steps for 32-bit inputs, worst case on
#    consecutive Fibonacci numbers), and the shift distances telescope: the
#    total number of urem iterations over a whole gcd is bounded by about
#    2 x 32 plus the number of Euclid steps.
#    Overflow care: before doubling t the routine checks t <= n/2 (n >> 1),
#    which guarantees 2t <= n without ever computing a value >= 2^32.
#
#  CALLING CONVENTION IN ACTION
#    gcd is a non-leaf routine: it calls urem, which overwrites ra and may
#    overwrite all a- and t-registers. The running pair (a, b) is therefore
#    kept in callee-saved registers s0 and s1, and gcd saves ra, s0 and s1
#    in a 16-byte stack frame (sp stays 16-byte aligned, as the ABI requires)
#    and restores them before returning.
#
#  REGISTER CONVENTION
#    gcd   input : a0 = a, a1 = b (unsigned)       output: a0 = gcd(a, b)
#          uses  : s0, s1 (saved/restored), ra (saved/restored), stack
#    urem  input : a0 = n, a1 = d (unsigned, d != 0)
#          output: a0 = n mod d
#          uses  : t0-t1 (caller-saved); leaf routine, no stack
#
#  COURSE LINK
#    Function calls, the stack and the caller/callee-saved register split of
#    the RISC-V ABI; binary long division built from compare, shift and
#    subtract.
# =============================================================================

        .text
        .globl  gcd
        .globl  urem

gcd:
        addi    sp, sp, -16         # stack frame: ra, s0, s1 (+4 padding)
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        sw      s1, 4(sp)
        mv      s0, a0              # s0 = a
        mv      s1, a1              # s1 = b
gcd_loop:
        beqz    s1, gcd_done        # gcd(a, 0) = a
        mv      a0, s0
        mv      a1, s1
        call    urem                # a0 = a mod b
        mv      s0, s1              # (a, b) <- (b, a mod b)
        mv      s1, a0
        j       gcd_loop
gcd_done:
        mv      a0, s0
        lw      s1, 4(sp)
        lw      s0, 8(sp)
        lw      ra, 12(sp)
        addi    sp, sp, 16
        ret

urem:
        bltu    a0, a1, urem_done   # n < d: n is already the remainder
        mv      t0, a1              # t0 = d << k, aligned under n
urem_align:
        srli    t1, a0, 1           # n / 2
        bgtu    t0, t1, urem_sub    # doubling t0 would exceed n
        slli    t0, t0, 1
        j       urem_align
urem_sub:                           # invariant: n < 2 * t0
        bltu    a0, t0, urem_skip
        sub     a0, a0, t0
urem_skip:
        beq     t0, a1, urem_done   # last step was with d itself
        srli    t0, t0, 1
        j       urem_sub
urem_done:
        ret

# -----------------------------------------------------------------------------
#  Demo: gcd(1071, 462) = 21 (Euclid's own example) and
#        gcd(2971215073, 1836311903) = 1 (consecutive Fibonacci numbers,
#        the worst case); prints "21 1".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 1071
        li      a1, 462
        call    gcd
        mv      s2, a0
        li      a0, 2971215073
        li      a1, 1836311903
        call    gcd
        mv      s3, a0

        mv      a0, s2
        li      a7, 1
        ecall
        li      a0, ' '
        li      a7, 11
        ecall
        mv      a0, s3
        li      a7, 1
        ecall
        li      a0, '\n'
        li      a7, 11
        ecall

        li      a7, 10
        ecall
