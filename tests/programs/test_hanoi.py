"""Tests for programs/functions/hanoi.s."""

import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/functions/hanoi.s"
GUARD = b"\xA5\x5A\xC3\x3C"


def reference_moves(n, src, dst, via):
    """Python generator of the classic recursive solution."""
    if n == 0:
        return
    yield from reference_moves(n - 1, src, via, dst)
    yield (src, dst)
    yield from reference_moves(n - 1, via, dst, src)


def simulate(n, moves, src, dst, via):
    """Play the moves on real pegs; return True if they are legal and solve the puzzle."""
    pegs = {src: list(range(n, 0, -1)), dst: [], via: []}
    for a, b in moves:
        if not pegs[a] or (pegs[b] and pegs[b][-1] < pegs[a][-1]):
            return False
        pegs[b].append(pegs[a].pop())
    return pegs[dst] == list(range(n, 0, -1))


class HanoiTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def solve(self, n, src=0, dst=2, via=1):
        size = 2 * (2**n - 1)
        buf = self.m.bytes_(bytes([0xEE]) * size + GUARD)
        self.m.cpu.steps = 0
        count = self.m.call("hanoi", n, src, dst, via, buf)
        raw = self.m.read_bytes(buf, size)
        moves = [(raw[2 * k], raw[2 * k + 1]) for k in range(size // 2)]
        self.assertEqual(self.m.read_bytes(buf.address + size, 4), GUARD, "wrote past the move list")
        return count, moves

    def check(self, n, src=0, dst=2, via=1):
        count, moves = self.solve(n, src, dst, via)
        self.assertEqual(count, 2**n - 1)
        expected = list(reference_moves(n, src, dst, via))
        # report the first wrong move (a full list diff of 2^n moves is very slow)
        for k, (got, want) in enumerate(zip(moves, expected)):
            self.assertEqual(got, want, f"n={n}: move #{k} is {got}, expected {want}")
        self.assertTrue(simulate(n, moves, src, dst, via))

    def test_zero_disks(self):
        self.check(0)

    def test_one_disk(self):
        self.check(1)

    def test_small(self):
        for n in range(2, 8):
            self.check(n)

    def test_larger(self):
        self.check(10)

    def test_letter_pegs(self):
        self.check(3, ord("A"), ord("C"), ord("B"))
        count, moves = self.solve(3, ord("A"), ord("C"), ord("B"))
        self.assertEqual(" ".join(chr(a) + chr(b) for a, b in moves), "AC AB CB AC BA BC AC")

    def test_all_peg_permutations(self):
        from itertools import permutations
        for src, dst, via in permutations((1, 2, 3)):
            self.check(4, src, dst, via)

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.reg("s0"), 7)
        self.assertEqual(cpu.output.split(), ["AC", "AB", "CB", "AC", "BA", "BC", "AC"])


if __name__ == "__main__":
    unittest.main()
