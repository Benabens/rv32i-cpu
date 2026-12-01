# =============================================================================
# hanoi.s -- Towers of Hanoi: recursive solver that records every move
# =============================================================================
#
# What it computes
#   hanoi(a0 = n, a1 = from, a2 = to, a3 = via, a4 = buf)
#     -> a0 = number of moves (2^n - 1)
#   and writes the move list into buf: move number k occupies the two bytes
#   buf[2k] = source peg, buf[2k+1] = destination peg. Peg identifiers are
#   arbitrary byte values chosen by the caller (e.g. 0, 1, 2 or 'A', 'B',
#   'C'). buf must hold 2 * (2^n - 1) bytes; nothing past that is written.
#   n = 0 writes nothing and returns 0.
#
# Algorithm
#   To move n disks from `from` to `to`:
#     1. move the top n-1 disks from `from` to `via`  (using `to` as spare),
#     2. move the largest disk from `from` to `to`    (record one move),
#     3. move the n-1 disks from `via` to `to`        (using `from` as spare).
#   The recursive worker hanoi_rec threads the write pointer through the
#   calls: it receives the current position in buf (a4) and returns the
#   position just after the moves it recorded (a0). The public routine
#   hanoi then derives the number of moves from how far the pointer moved:
#   count = (end - buf) / 2, a single shift -- no counter needed.
#
# Stack frames
#   hanoi_rec needs n, from, to and via after its first recursive call, so
#   they live in s0-s3, which are saved with ra in a 32-byte frame:
#       28(sp) ra   24(sp) s0 = n   20(sp) s1 = from
#       16(sp) s2 = to   12(sp) s3 = via   0..11(sp) padding
#   The recursion depth is n, so the stack use is 32*n bytes while the
#   number of moves grows as 2^n.
#   hanoi (the wrapper) is non-leaf too: it saves ra and s0 (s0 = buf start).
#
# Register convention
#   hanoi    : in a0 = n, a1 = from, a2 = to, a3 = via, a4 = buf
#              out a0 = number of moves
#   hanoi_rec: same inputs, out a0 = updated write pointer
#
# Course link
#   Multiple recursion, passing and returning state through argument
#   registers, saving several callee-saved registers, byte stores (sb).
# =============================================================================

        .text

# -----------------------------------------------------------------------------
# hanoi(a0 = n, a1 = from, a2 = to, a3 = via, a4 = buf) -> a0 = move count
# -----------------------------------------------------------------------------
hanoi:
        addi    sp, sp, -16
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        mv      s0, a4              # remember where the list starts
        call    hanoi_rec           # a0 = end of the list
        sub     a0, a0, s0          # bytes written
        srli    a0, a0, 1           # two bytes per move
        lw      s0, 8(sp)
        lw      ra, 12(sp)
        addi    sp, sp, 16
        ret

# -----------------------------------------------------------------------------
# hanoi_rec(a0 = n, a1 = from, a2 = to, a3 = via, a4 = ptr) -> a0 = new ptr
# -----------------------------------------------------------------------------
hanoi_rec:
        bnez    a0, hr_recurse
        mv      a0, a4              # no disk: nothing recorded
        ret
hr_recurse:
        addi    sp, sp, -32
        sw      ra, 28(sp)
        sw      s0, 24(sp)
        sw      s1, 20(sp)
        sw      s2, 16(sp)
        sw      s3, 12(sp)
        mv      s0, a0              # n
        mv      s1, a1              # from
        mv      s2, a2              # to
        mv      s3, a3              # via
        # 1. n-1 disks: from -> via, spare = to   (a4 = ptr is passed along)
        addi    a0, s0, -1
        mv      a1, s1
        mv      a2, s3
        mv      a3, s2
        call    hanoi_rec           # a0 = ptr after step 1
        # 2. the largest disk: from -> to
        sb      s1, 0(a0)
        sb      s2, 1(a0)
        addi    a4, a0, 2           # ptr for step 3
        # 3. n-1 disks: via -> to, spare = from
        addi    a0, s0, -1
        mv      a1, s3
        mv      a2, s2
        mv      a3, s1
        call    hanoi_rec           # a0 = ptr after step 3 (our result)
        lw      s3, 12(sp)
        lw      s2, 16(sp)
        lw      s1, 20(sp)
        lw      s0, 24(sp)
        lw      ra, 28(sp)
        addi    sp, sp, 32
        ret

# -----------------------------------------------------------------------------
# Demo: 3 disks from 'A' to 'C' via 'B'. Prints the 7 moves
#   AC AB CB AC BA BC AC
# -----------------------------------------------------------------------------
        .data
demo_moves:
        .space  16                  # 7 moves * 2 bytes (+ padding)

        .text
_start:
        li      a0, 3
        li      a1, 'A'
        li      a2, 'C'
        li      a3, 'B'
        la      a4, demo_moves
        call    hanoi
        mv      s0, a0              # 7
        la      s1, demo_moves      # s1 = cursor, s2 = moves left
        mv      s2, s0
demo_print:
        beqz    s2, demo_exit
        lbu     a0, 0(s1)           # source peg
        li      a7, 11
        ecall
        lbu     a0, 1(s1)           # destination peg
        ecall
        li      a0, 32              # space
        ecall
        addi    s1, s1, 2
        addi    s2, s2, -1
        j       demo_print
demo_exit:
        li      a7, 10
        ecall
