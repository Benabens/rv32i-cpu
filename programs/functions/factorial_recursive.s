# =============================================================================
# factorial_recursive.s -- recursive n! with a software multiplier
# =============================================================================
#
# What it computes
#   factorial(a0 = n)      ->  a0 = n! mod 2^32       (0! = 1! = 1)
#   mul32(a0 = x, a1 = y)  ->  a0 = (x * y) mod 2^32  (helper routine)
#   n is unsigned. 13! already exceeds 2^32, so from n = 13 on the result is
#   the low 32 bits of the true factorial, and from n = 34 on it is 0
#   (34! contains 2^32 as a factor).
#
# Algorithm
#   factorial is written exactly like the mathematical definition:
#       fact(n) = 1                  if n <= 1
#               = n * fact(n - 1)    otherwise
#   Base RV32I has no multiply instruction (that is the M extension), so the
#   product is computed by mul32 with the shift-and-add method taught for
#   binary multiplication by hand:
#       result = 0
#       while y != 0:
#           if (y & 1): result += x      (add the current partial product)
#           x <<= 1;  y >>= 1            (next bit of y has twice the weight)
#   Only the low 32 bits are kept, which is the correct product modulo 2^32
#   whatever the signs (two's complement multiplication).
#
# The stack frame (why factorial needs one)
#   factorial is NON-LEAF: it calls itself and mul32. A `call` overwrites ra,
#   so the return address must be saved before the first call. n is still
#   needed after the recursive call returns, and the callee may destroy every
#   a- and t-register, so n is kept in the callee-saved register s0 -- whose
#   previous value (the caller's s0) must in turn be saved and restored.
#   Frame layout (16 bytes, keeping sp 16-byte aligned as the ABI asks):
#       12(sp)  saved ra
#        8(sp)  saved s0
#        4(sp)  unused (padding)
#        0(sp)  unused (padding)
#   Depth n recursion uses 16*n bytes of stack. mul32 is a leaf and uses only
#   t-registers, so it needs no frame at all.
#
# Register convention
#   factorial: in a0 = n, out a0 = n!; saves/restores ra and s0
#   mul32    : in a0 = x, a1 = y, out a0 = x*y; uses t0, t1 (and a0, a1)
#
# Course link
#   Procedure calls (jal / jalr), the RISC-V calling convention (caller- vs
#   callee-saved registers), the stack as LIFO storage for activation
#   records, and multiplication as repeated shifts and additions.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# factorial(a0 = n) -> a0 = n! mod 2^32
# -----------------------------------------------------------------------------
factorial:
        li      t0, 2
        bltu    a0, t0, fact_base   # n <= 1 (unsigned): base case, no frame
        addi    sp, sp, -16         # push the activation record
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        mv      s0, a0              # keep n across the calls
        addi    a0, a0, -1
        call    factorial           # a0 = (n-1)!
        mv      a1, s0              # a1 = n
        call    mul32               # a0 = (n-1)! * n
        lw      s0, 8(sp)           # restore the caller's s0
        lw      ra, 12(sp)          # and our return address
        addi    sp, sp, 16          # pop the activation record
        ret
fact_base:
        li      a0, 1
        ret

# -----------------------------------------------------------------------------
# mul32(a0 = x, a1 = y) -> a0 = x * y mod 2^32   (shift-and-add, leaf)
# -----------------------------------------------------------------------------
mul32:
        li      t0, 0               # result
mul_loop:
        beqz    a1, mul_done        # no bits of y left
        andi    t1, a1, 1           # lowest bit of y
        beqz    t1, mul_skip
        add     t0, t0, a0          # bit set: add the shifted multiplicand
mul_skip:
        slli    a0, a0, 1           # multiplicand * 2
        srli    a1, a1, 1           # next bit of the multiplier
        j       mul_loop
mul_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
# Demo: 10! = 3628800 is printed.
# -----------------------------------------------------------------------------
        .text
_start:
        li      a0, 10
        call    factorial
        mv      s0, a0
        li      a7, 1
        ecall
        li      a7, 10
        ecall
