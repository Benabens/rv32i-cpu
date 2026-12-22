"""Tests for programs/memory/array_sum.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/array_sum.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def reference_sum(values):
    """Sum modulo 2^32, reinterpreted as a signed 32-bit integer."""
    total = 0
    for v in values:
        total = (total + v) & 0xFFFFFFFF
    return total - (1 << 32) if total >= 1 << 31 else total


def random_word(rng):
    kind = rng.random()
    if kind < 0.15:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1])
    if kind < 0.5:
        return rng.randint(-100, 100)
    return rng.randint(INT_MIN, INT_MAX)


class ArraySumTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, values):
        buf = self.m.words(list(values) + [GUARD])
        got = to_s32(self.m.call("array_sum", buf, len(values)))
        self.assertEqual(got, reference_sum(values), values)
        # the routine only reads: the word after the array must be intact
        self.assertEqual(self.m.read_words(buf.address + 4 * len(values), 1, signed=False), [GUARD])
        self.assertEqual(self.m.read_words(buf, len(values)), list(values))

    def test_empty(self):
        self.check([])

    def test_single(self):
        for v in (0, 1, -1, 42, INT_MIN, INT_MAX):
            self.check([v])

    def test_small(self):
        self.check([1, 2, 3, 4, 5])
        self.check([3, -7, 12, 40, -1])
        self.check([10, -10, 10, -10])

    def test_all_negative(self):
        self.check([-1, -2, -3, -4, -5, -6])

    def test_wraparound(self):
        self.check([INT_MAX, 1])            # wraps to INT_MIN
        self.check([INT_MIN, -1])           # wraps to INT_MAX
        self.check([INT_MAX] * 7)
        self.check([INT_MIN, INT_MIN])      # = 0 modulo 2^32

    def test_duplicates(self):
        self.check([7] * 33)

    def test_randomized(self):
        rng = random.Random(173)
        for _ in range(60):
            n = rng.randint(0, 40)
            self.check([random_word(rng) for _ in range(n)])

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(to_u32(cpu.reg("s0")), 47)


if __name__ == "__main__":
    unittest.main()
