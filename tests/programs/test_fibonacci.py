"""Tests for programs/functions/fibonacci.s (fib_iter and fib_rec)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/functions/fibonacci.s"


def reference(n):
    a, b = 0, 1
    for _ in range(n):
        a, b = b, a + b
    return a % 2**32


class FibonacciTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def call(self, routine, n):
        self.m.cpu.steps = 0   # each call gets the full step budget
        return self.m.call(routine, n)

    def test_reference_sanity(self):
        self.assertEqual([reference(n) for n in range(10)], [0, 1, 1, 2, 3, 5, 8, 13, 21, 34])

    def test_iter_small(self):
        for n in range(30):
            self.assertEqual(self.call("fib_iter", n), reference(n), n)

    def test_iter_wraps_modulo_2_32(self):
        for n in (47, 48, 50, 100, 300):
            self.assertEqual(self.call("fib_iter", n), reference(n), n)

    def test_rec_small(self):
        for n in range(18):
            self.assertEqual(self.call("fib_rec", n), reference(n), n)

    def test_rec_deeper(self):
        self.assertEqual(self.call("fib_rec", 20), reference(20))

    def test_both_agree(self):
        rng = random.Random(55)
        for n in [0, 1, 2] + [rng.randint(3, 19) for _ in range(12)]:
            self.assertEqual(self.call("fib_iter", n), self.call("fib_rec", n), n)

    def test_iter_randomized(self):
        rng = random.Random(89)
        for _ in range(30):
            n = rng.randint(0, 500)
            self.assertEqual(self.call("fib_iter", n), reference(n), n)

    def test_rec_call_count(self):
        """fib_rec(n) performs 2*F(n+1) - 1 calls: check the exponential cost."""
        self.call("fib_rec", 15)
        steps15 = self.m.cpu.steps
        self.call("fib_rec", 16)
        steps16 = self.m.cpu.steps
        ratio = steps16 / steps15
        self.assertAlmostEqual(ratio, (2 * reference(17) - 1) / (2 * reference(16) - 1), delta=0.05)

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((cpu.reg("s0"), cpu.reg("s1")), (610, 610))


if __name__ == "__main__":
    unittest.main()
