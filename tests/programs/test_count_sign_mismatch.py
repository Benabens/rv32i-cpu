"""Tests for programs/memory/count_sign_mismatch.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/count_sign_mismatch.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def reference(a, b):
    return sum(1 for x, y in zip(a, b) if (x < 0) != (y < 0))


def random_word(rng):
    if rng.random() < 0.2:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1])
    return rng.randint(INT_MIN, INT_MAX)


class CountSignMismatchTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, a, b):
        assert len(a) == len(b)
        ba = self.m.words(list(a) + [GUARD])
        bb = self.m.words(list(b) + [GUARD])
        got = self.m.call("count_sign_mismatch", ba, bb, len(a))
        self.assertEqual(got, reference(a, b), (a, b))
        self.assertEqual(self.m.read_words(ba, len(a)), list(a))
        self.assertEqual(self.m.read_words(bb, len(b)), list(b))

    def test_empty(self):
        self.check([], [])

    def test_single(self):
        self.check([1], [-1])
        self.check([-1], [-1])
        self.check([0], [5])
        self.check([0], [-5])
        self.check([INT_MIN], [INT_MAX])

    def test_zero_is_non_negative(self):
        self.check([0, 0, 0, 0], [0, -1, 1, INT_MIN])

    def test_all_negative(self):
        self.check([-1, -2, -3, INT_MIN], [-9, -8, -7, -6])

    def test_all_mismatch(self):
        self.check([1, -2, 3, -4, 5], [-1, 2, -3, 4, -5])

    def test_same_array(self):
        values = [5, -6, 0, INT_MIN, INT_MAX]
        self.check(values, values)

    def test_randomized(self):
        rng = random.Random(11)
        for _ in range(60):
            n = rng.randint(0, 30)
            self.check([random_word(rng) for _ in range(n)], [random_word(rng) for _ in range(n)])

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.reg("s0"), 3)


if __name__ == "__main__":
    unittest.main()
