"""Tests for programs/memory/array_sum_checked.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/array_sum_checked.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def reference(values):
    """(partial_sum, overflow_flag, index) using unbounded Python integers."""
    total = 0
    for i, v in enumerate(values):
        candidate = total + v
        if not INT_MIN <= candidate <= INT_MAX:
            return total, 1, i
        total = candidate
    return total, 0, len(values)


def random_word(rng):
    kind = rng.random()
    if kind < 0.2:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1, INT_MAX - 5, INT_MIN + 5])
    if kind < 0.5:
        return rng.randint(-1000, 1000)
    return rng.randint(INT_MIN, INT_MAX)


class ArraySumCheckedTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, values):
        buf = self.m.words(list(values) + [GUARD])
        a0 = to_s32(self.m.call("array_sum_checked", buf, len(values)))
        got = (a0, self.m.reg("a1"), self.m.reg("a2"))
        self.assertEqual(got, reference(values), values)
        self.assertEqual(self.m.read_words(buf.address + 4 * len(values), 1, signed=False), [GUARD])

    def test_empty(self):
        self.check([])

    def test_single(self):
        for v in (0, -1, INT_MIN, INT_MAX):
            self.check([v])

    def test_no_overflow(self):
        self.check([1, 2, 3, -4])
        self.check([INT_MAX, INT_MIN])           # = -1, opposite signs never overflow
        self.check([INT_MIN, INT_MAX, INT_MAX])  # -1 + INT_MAX fits
        self.check([-5] * 20)

    def test_positive_overflow(self):
        self.check([INT_MAX, 1])
        self.check([0x7FFFFFF0, 10, 100, -5])    # the demo case: index 2
        self.check([2**30, 2**30, 5])

    def test_negative_overflow(self):
        self.check([INT_MIN, -1])
        self.check([-(2**30), -(2**30), -1, 7])
        self.check([10, INT_MIN, -11])

    def test_overflow_at_first_element_impossible(self):
        # starting from 0, the first element alone can never overflow
        self.check([INT_MIN])
        self.check([INT_MAX])

    def test_boundaries_exact(self):
        self.check([INT_MAX - 1, 1])             # reaches INT_MAX exactly: ok
        self.check([INT_MIN + 1, -1])            # reaches INT_MIN exactly: ok
        self.check([INT_MAX - 1, 1, 1])          # then overflows

    def test_randomized(self):
        rng = random.Random(2026)
        flagged = 0
        for _ in range(80):
            n = rng.randint(0, 25)
            values = [random_word(rng) for _ in range(n)]
            flagged += reference(values)[1]
            self.check(values)
        self.assertGreater(flagged, 10)  # the random set really exercises overflow

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((to_u32(cpu.reg("s0")), cpu.reg("s1"), cpu.reg("s2")), (0x7FFFFFFA, 1, 2))


if __name__ == "__main__":
    unittest.main()
