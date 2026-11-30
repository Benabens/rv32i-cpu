"""Tests for programs/control/binary_search.s (first occurrence or -1)."""

import bisect
import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/control/binary_search.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1


def reference(values, key):
    i = bisect.bisect_left(values, key)
    return i if i < len(values) and values[i] == key else -1


class BinarySearchTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, values, key):
        assert values == sorted(values)
        buf = self.m.words(values)
        got = to_s32(self.m.call("binary_search", buf, len(values), key))
        self.assertEqual(got, reference(values, key), (values, key))

    def check_all_keys(self, values):
        """Every present key, plus every gap between and around them."""
        keys = set(values)
        for v in values:
            if v > INT_MIN:
                keys.add(v - 1)
            if v < INT_MAX:
                keys.add(v + 1)
        for k in sorted(keys):
            self.check(values, k)

    def test_empty(self):
        self.check([], 0)
        self.check([], INT_MIN)

    def test_single(self):
        self.check_all_keys([5])
        self.check_all_keys([INT_MIN])
        self.check_all_keys([INT_MAX])

    def test_odd_and_even_sizes(self):
        self.check_all_keys([1, 3, 5, 7, 9])
        self.check_all_keys([1, 3, 5, 7, 9, 11])

    def test_negative_values(self):
        self.check_all_keys([-40, -7, -3, -1])
        self.check_all_keys([INT_MIN, -1, 0, 1, INT_MAX])

    def test_duplicates_return_first_index(self):
        self.check_all_keys([2, 2, 2, 2])
        self.check_all_keys([-40, -7, 0, 3, 8, 23, 23, 51, 99])
        self.check_all_keys([1, 1, 2, 2, 2, 3, 9, 9])

    def test_large_array(self):
        values = list(range(-3000, 3000, 3))
        for k in (-3000, -2999, 0, 1, 2997, 2998, 5000, -5000):
            self.check(values, k)

    def test_logarithmic_cost(self):
        n = 1024
        buf = self.m.words(list(range(n)))
        self.m.cpu.steps = 0
        self.m.call("binary_search", buf, n, 777)
        self.assertLess(self.m.cpu.steps, 200)  # ~11 iterations, not ~1000

    def test_randomized(self):
        rng = random.Random(1999)
        for _ in range(40):
            n = rng.randint(0, 40)
            if rng.random() < 0.5:
                values = sorted(rng.randint(-20, 20) for _ in range(n))
            else:
                values = sorted(rng.randint(INT_MIN, INT_MAX) for _ in range(n))
            for _ in range(5):
                key = rng.choice(values) if values and rng.random() < 0.6 else rng.randint(-25, 25)
                self.check(values, key)

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((cpu.sreg("s0"), cpu.sreg("s1")), (5, -1))


if __name__ == "__main__":
    unittest.main()
