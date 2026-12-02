"""Tests for programs/functions/factorial_recursive.s (factorial and mul32)."""

import math
import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/functions/factorial_recursive.s"


class Mul32Test(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, x, y):
        got = self.m.call("mul32", x, y)
        self.assertEqual(got, (to_u32(x) * to_u32(y)) % 2**32, (x, y))

    def test_small(self):
        for x in range(0, 12):
            for y in range(0, 12):
                self.check(x, y)

    def test_signed_operands(self):
        # low 32 bits of a product do not depend on signedness
        self.check(-1, -1)
        self.check(-7, 6)
        self.check(2**31, 2)

    def test_randomized(self):
        rng = random.Random(3)
        for _ in range(60):
            self.check(rng.getrandbits(32), rng.getrandbits(32))


class FactorialTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, n):
        self.m.cpu.steps = 0   # each call gets the full step budget
        got = self.m.call("factorial", n)
        self.assertEqual(got, math.factorial(n) % 2**32, n)

    def test_base_cases(self):
        self.check(0)
        self.check(1)

    def test_fits_in_32_bits(self):
        for n in range(2, 13):
            self.check(n)

    def test_wraps_modulo_2_32(self):
        for n in (13, 20, 33):
            self.check(n)

    def test_zero_from_34(self):
        for n in (34, 40, 50):
            self.check(n)

    def test_all_up_to_60(self):
        for n in range(61):
            self.check(n)

    def test_stack_balanced_and_bounded(self):
        """sp is restored (checked by the harness) and only 16 bytes/level are used."""
        n = 12
        self.m.call("factorial", n)
        lowest = min(
            addr for addr in range(0x7FFFFFF0 - 16 * n - 64, 0x7FFFFFF0, 4)
            if self.m.cpu.load_word(addr) != 0
        )
        self.assertGreaterEqual(lowest, 0x7FFFFFF0 - 16 * (n - 1))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.reg("s0"), 3628800)


if __name__ == "__main__":
    unittest.main()
