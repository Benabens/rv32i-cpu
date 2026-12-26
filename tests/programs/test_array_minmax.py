"""Tests for programs/memory/array_minmax.s (precondition: n >= 1)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/array_minmax.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def random_word(rng):
    kind = rng.random()
    if kind < 0.15:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1])
    if kind < 0.5:
        return rng.randint(-20, 20)
    return rng.randint(INT_MIN, INT_MAX)


class ArrayMinMaxTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, values):
        buf = self.m.words(list(values) + [GUARD])
        lo = to_s32(self.m.call("array_minmax", buf, len(values)))
        hi = self.m.reg("a1", signed=True)
        self.assertEqual((lo, hi), (min(values), max(values)), values)
        self.assertEqual(self.m.read_words(buf, len(values) + 1, signed=False)[-1], GUARD)

    def test_single(self):
        for v in (0, -1, 7, INT_MIN, INT_MAX):
            self.check([v])

    def test_two(self):
        self.check([1, 2])
        self.check([2, 1])
        self.check([-1, 1])        # unsigned comparison would get this wrong

    def test_all_negative(self):
        self.check([-5, -3, -9, -1, -100])

    def test_extremes(self):
        self.check([0, INT_MAX, INT_MIN, 5])
        self.check([INT_MIN, INT_MIN])
        self.check([INT_MAX, -1, INT_MAX])

    def test_min_or_max_at_ends(self):
        self.check([-10, 1, 2, 3, 10])
        self.check([10, 1, 2, 3, -10])

    def test_duplicates(self):
        self.check([4] * 17)

    def test_sorted_and_reverse(self):
        self.check(list(range(-8, 9)))
        self.check(list(range(8, -9, -1)))

    def test_randomized(self):
        rng = random.Random(7)
        for _ in range(60):
            n = rng.randint(1, 35)
            self.check([random_word(rng) for _ in range(n)])

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((cpu.sreg("s0"), cpu.sreg("s1")), (-12, 33))


if __name__ == "__main__":
    unittest.main()
