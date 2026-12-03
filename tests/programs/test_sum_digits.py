"""Tests for programs/functions/sum_digits.s (sum_digits and divu10)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/functions/sum_digits.s"


def reference(x):
    return sum(int(d) for d in str(x))


class DivU10Test(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, x):
        q = self.m.call("divu10", x)
        self.assertEqual((q, self.m.reg("a1")), divmod(x, 10), x)

    def test_small(self):
        for x in range(0, 120):
            self.check(x)

    def test_extremes(self):
        for x in (2**31 - 1, 2**31, 2**32 - 1, 4294967290, 1000000000):
            self.check(x)

    def test_randomized(self):
        rng = random.Random(10)
        for _ in range(60):
            self.check(rng.getrandbits(32))


class SumDigitsTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, x):
        self.m.cpu.steps = 0
        self.assertEqual(self.m.call("sum_digits", x), reference(x), x)

    def test_zero(self):
        self.check(0)

    def test_single_digits(self):
        for x in range(10):
            self.check(x)

    def test_examples(self):
        self.check(1234)
        self.check(2026)
        self.check(1000000000)
        self.check(999999999)

    def test_unsigned_extremes(self):
        self.check(2**32 - 1)   # passed as 0xFFFFFFFF: must be read as unsigned
        self.check(2**31)
        self.check(2**31 - 1)

    def test_randomized(self):
        rng = random.Random(173)
        for _ in range(60):
            self.check(rng.getrandbits(rng.randint(1, 32)))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((cpu.reg("s0"), cpu.reg("s1")), (10, 57))


if __name__ == "__main__":
    unittest.main()
