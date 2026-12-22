# =============================================================================
# array_sum.s -- sum of an array of signed 32-bit words
# =============================================================================
#
# What it computes
#   array_sum(a0 = &A[0], a1 = n)  ->  a0 = A[0] + A[1] + ... + A[n-1]
#   The sum is computed modulo 2^32, exactly like a C `int32_t` accumulator
#   on real hardware: an overflow silently wraps around (see
#   array_sum_checked.s for a version that detects it). n = 0 returns 0.
#
# Algorithm
#   Instead of keeping an index i and recomputing &A[i] = A + 4*i at every
#   iteration, the loop walks a pointer from A to an end pointer
#   end = A + 4*n (computed once with a shift: 4*n = n << 2, no multiplier
#   needed). The loop test is then a single unsigned comparison of two
#   addresses, `bgeu ptr, end`.
#
# Register convention (standard RISC-V ABI, leaf routine)
#   in : a0 = base address of A (word aligned), a1 = n (number of words)
#   out: a0 = sum (mod 2^32)
#   uses only temporaries t0-t2; no stack frame is needed because the routine
#   calls nobody and touches no callee-saved register.
#
# Course link: memory access
#   * `lw` reads 4 consecutive bytes at a word-aligned address; consecutive
#     elements of a word array are therefore 4 bytes apart, which is why the
#     pointer advances by 4 and not by 1.
#   * Addresses are unsigned quantities, hence `bgeu` rather than `bge`.
#   * `add` ignores overflow: two's complement addition is the same circuit
#     for signed and unsigned numbers, only the interpretation changes.
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# array_sum(a0 = base, a1 = n) -> a0 = sum
# -----------------------------------------------------------------------------
array_sum:
        li      t0, 0               # t0 = running sum
        slli    t1, a1, 2           # t1 = 4*n = size of the array in bytes
        add     t1, a0, t1          # t1 = end pointer (one past the last word)
as_loop:
        bgeu    a0, t1, as_done     # pointer reached the end -> finished
        lw      t2, 0(a0)           # t2 = *ptr
        add     t0, t0, t2          # sum += *ptr (wraps modulo 2^32)
        addi    a0, a0, 4           # ptr++ (one word = 4 bytes)
        j       as_loop
as_done:
        mv      a0, t0              # return value goes in a0
        ret

# -----------------------------------------------------------------------------
# Demo: sum the sample array and print the result (expected: 47).
#   python3 -m rvsim run programs/memory/array_sum.s --regs
# -----------------------------------------------------------------------------
        .data
demo_array:
        .word   3, -7, 12, 40, -1
demo_msg:
        .asciz  "sum = "

        .text
_start:
        la      a0, demo_array
        li      a1, 5
        call    array_sum
        mv      s0, a0              # keep the result (s0 is visible in --regs)
        la      a0, demo_msg
        li      a7, 4               # print string
        ecall
        mv      a0, s0
        li      a7, 1               # print integer
        ecall
        li      a7, 10              # exit
        ecall
