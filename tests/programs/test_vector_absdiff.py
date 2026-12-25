"""Tests for programs/memory/vector_absdiff.s."""

import random
import unittest

from tests.programs.harness import REPO, Machine, run_program, to_s32, to_u32

PATH = "programs/memory/vector_absdiff.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def reference(a, b):
    """Exact |a - b|, which always fits in an unsigned 32-bit word."""
    return [abs(x - y) for x, y in zip(a, b)]


def random_word(rng):
    kind = rng.random()
    if kind < 0.2:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1])
    if kind < 0.5:
        return rng.randint(-50, 50)
    return rng.randint(INT_MIN, INT_MAX)


class VectorAbsDiffTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, a, b):
        n = len(a)
        ba, bb = self.m.words(list(a)), self.m.words(list(b))
        out = self.m.words([0x11111111] * n + [GUARD])
        self.m.call("vector_absdiff", ba, bb, out, n)
        self.assertEqual(self.m.read_words(out, n, signed=False), reference(a, b), (a, b))
        self.assertEqual(self.m.read_words(out.address + 4 * n, 1, signed=False), [GUARD])
        self.assertEqual(self.m.read_words(ba, n), list(a))
        self.assertEqual(self.m.read_words(bb, n), list(b))

    def test_no_sub_or_neg_instruction(self):
        """The routine must subtract with not + 1 + add, never with sub/neg."""
        mnemonics = set()
        for line in (REPO / PATH).read_text().splitlines():
            code = line.split("#", 1)[0]          # drop comments
            code = code.split(":")[-1].strip()    # drop a leading label
            if code:
                mnemonics.add(code.split()[0].lower())
        self.assertIn("not", mnemonics)
        self.assertNotIn("sub", mnemonics)
        self.assertNotIn("neg", mnemonics)

    def test_empty(self):
        self.check([], [])

    def test_single(self):
        self.check([5], [3])
        self.check([3], [5])
        self.check([-4], [-4])

    def test_extremes(self):
        self.check([INT_MAX, INT_MIN, INT_MIN, 0, INT_MIN],
                   [INT_MIN, INT_MAX, 0, INT_MIN, INT_MIN])

    def test_all_negative(self):
        self.check([-1, -100, -7], [-50, -2, -7])

    def test_demo_values(self):
        self.check([10, -3, 42, INT_MAX], [3, 4, 42, INT_MIN])

    def test_randomized(self):
        rng = random.Random(42)
        for _ in range(60):
            n = rng.randint(0, 20)
            self.check([random_word(rng) for _ in range(n)], [random_word(rng) for _ in range(n)])

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual([cpu.reg(r) for r in ("s0", "s1", "s2", "s3")], [7, 7, 0, 0xFFFFFFFF])


if __name__ == "__main__":
    unittest.main()
