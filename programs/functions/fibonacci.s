# =============================================================================
# fibonacci.s -- Fibonacci numbers, iteratively and recursively
# =============================================================================
#
# What it computes
#   fib_iter(a0 = n)  ->  a0 = F(n) mod 2^32
#   fib_rec (a0 = n)  ->  a0 = F(n) mod 2^32
#   with F(0) = 0, F(1) = 1, F(n) = F(n-1) + F(n-2). Both routines must
#   return the same value for every n (the tests check it).
#
# Two algorithms, two costs
#   fib_iter keeps only the last two values in registers and slides them
#   n times: (a, b) <- (b, a + b). n additions, no memory traffic at all.
#
#   fib_rec is the literal recursive definition. It makes F(n+1)*2 - 1
#   calls in total (exponential: about 22 000 calls for n = 20), which makes
#   it a good stress test for the calling convention rather than a good way
#   to compute Fibonacci numbers.
#
# The stack frame of fib_rec
#   Two values must survive across calls: n (needed to compute n - 2 after
#   the first call) and F(n-1) (needed after the second call). They are kept
#   in callee-saved registers s0 and s1, which therefore have to be saved on
#   entry and restored before returning, together with ra:
#       12(sp)  saved ra
#        8(sp)  saved s0        (s0 = n inside this activation)
#        4(sp)  saved s1        (s1 = F(n-1) inside this activation)
#        0(sp)  padding         (frame size kept a multiple of 16)
#   The base cases n = 0 and n = 1 return n immediately, without building
#   a frame (a leaf path inside a non-leaf routine).
#
# Register convention
#   fib_iter: in a0 = n, out a0; uses t0-t2 only (leaf)
#   fib_rec : in a0 = n, out a0; saves/restores ra, s0, s1 (non-leaf)
#
# Course link
#   Iteration vs recursion, activation records on the stack, callee-saved
#   registers, cost of procedure calls.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# fib_iter(a0 = n) -> a0 = F(n)
# -----------------------------------------------------------------------------
fib_iter:
        li      t0, 0               # a = F(0)
        li      t1, 1               # b = F(1)
fi_loop:
        beqz    a0, fi_done         # after n steps, a = F(n)
        add     t2, t0, t1          # a + b
        mv      t0, t1              # a <- b
        mv      t1, t2              # b <- a + b
        addi    a0, a0, -1
        j       fi_loop
fi_done:
        mv      a0, t0
        ret

# -----------------------------------------------------------------------------
# fib_rec(a0 = n) -> a0 = F(n)
# -----------------------------------------------------------------------------
fib_rec:
        li      t0, 2
        bltu    a0, t0, fr_base     # F(0) = 0, F(1) = 1: return n
        addi    sp, sp, -16
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        sw      s1, 4(sp)
        mv      s0, a0              # s0 = n
        addi    a0, s0, -1
        call    fib_rec             # a0 = F(n-1)
        mv      s1, a0              # s1 = F(n-1), survives the next call
        addi    a0, s0, -2
        call    fib_rec             # a0 = F(n-2)
        add     a0, a0, s1          # F(n) = F(n-2) + F(n-1)
        lw      s1, 4(sp)
        lw      s0, 8(sp)
        lw      ra, 12(sp)
        addi    sp, sp, 16
        ret
fr_base:
        ret                         # a0 already holds n = F(n)

# -----------------------------------------------------------------------------
# Demo: F(15) = 610 computed both ways; s0 = iterative, s1 = recursive.
# -----------------------------------------------------------------------------
        .text
_start:
        li      a0, 15
        call    fib_iter
        mv      s0, a0
        li      a0, 15
        call    fib_rec
        mv      s1, a0
        li      a7, 1               # print the recursive result
        ecall
        li      a7, 10
        ecall
