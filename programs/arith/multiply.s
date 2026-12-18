# =============================================================================
#  multiply.s  -  32 x 32 -> 32 bit multiplication by shift-and-add
# =============================================================================
#
#  WHAT IT COMPUTES
#    multiply(a, b) = a * b mod 2^32, the low 32 bits of the product: the
#    same result as the M-extension instruction "mul". The base RV32I ISA
#    has no multiply instruction, so it is built from shifts and adds.
#
#  ALGORITHM  (binary long multiplication)
#    Write b in binary, b = sum of b_i * 2^i. Then
#        a * b = sum over the 1 bits of b of  (a << i)
#    Loop: if the low bit of b is 1, add a to the product; then shift a left
#    (next partial product) and b right (next bit). Stop as soon as b = 0, so
#    the loop runs at most 32 times, and only as many times as the position
#    of the highest 1 bit of b.
#
#  WHY THE SIGNED RESULT IS ALSO CORRECT
#    A negative two's complement number x is stored as x + 2^32. The loop
#    multiplies these unsigned patterns:
#        (a + k*2^32) * (b + l*2^32) = a*b + (multiple of 2^32)
#    Modulo 2^32 the extra terms vanish, so the low 32 bits equal the low 32
#    bits of the true signed product. Only the HIGH half of a 64-bit product
#    depends on signedness (mulh vs mulhu); see fixed_point_mul.s.
#    The multiplier b is shifted with srli (logical) so that it reaches 0
#    even when it is negative; with srai a negative b would never become 0.
#    Bits of a shifted out on the left are the part of the product above
#    2^32, discarded by definition.
#
#  REGISTER CONVENTION
#    input : a0 = a, a1 = b (signed or unsigned)
#    output: a0 = a * b mod 2^32
#    uses  : t0-t1 (caller-saved); a0 and a1 are consumed; no stack
#
#  COURSE LINK
#    Binary multiplication as a sum of shifted partial products: the
#    algorithm executed by a sequential shift-and-add multiplier (one
#    partial product per clock cycle), and modular arithmetic in two's
#    complement.
# =============================================================================

        .text
        .globl  multiply

multiply:
        li      t0, 0               # t0 = product accumulator
mul_loop:
        beqz    a1, mul_done        # no 1 bits left in the multiplier
        andi    t1, a1, 1           # current multiplier bit
        beqz    t1, mul_skip
        add     t0, t0, a0          # add the partial product a << i
mul_skip:
        slli    a0, a0, 1           # next partial product
        srli    a1, a1, 1           # next multiplier bit (logical shift)
        j       mul_loop
mul_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
#  Demo: 1234 * 5678 = 7006652 and -7 * 6 = -42; prints "7006652 -42".
# -----------------------------------------------------------------------------
        .globl  _start
_start:
        li      a0, 1234
        li      a1, 5678
        call    multiply
        mv      s0, a0
        li      a0, -7
        li      a1, 6
        call    multiply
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
