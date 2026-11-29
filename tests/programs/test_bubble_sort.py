"""Tests for programs/control/bubble_sort.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/control/bubble_sort.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def random_word(rng):
    kind = rng.random()
    if kind < 0.15:
        return rng.choice([INT_MIN, INT_MAX, -1, 0, 1])
    if kind < 0.5:
        return rng.randint(-10, 10)
    return rng.randint(INT_MIN, INT_MAX)


class BubbleSortTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, values):
        n = len(values)
        before = self.m.words([GUARD])
        buf = self.m.words(list(values) + [GUARD])
        self.m.call("bubble_sort", buf, n)
        self.assertEqual(self.m.read_words(buf, n), sorted(values), values)
        self.assertEqual(self.m.read_words(buf.address + 4 * n, 1, signed=False), [GUARD])
        self.assertEqual(self.m.read_words(before, 1, signed=False), [GUARD])

    def test_empty(self):
        self.check([])

    def test_single(self):
        self.check([INT_MIN])

    def test_two(self):
        self.check([2, 1])
        self.check([1, 2])
        self.check([1, -1])  # signed order

    def test_already_sorted(self):
        self.check(list(range(-10, 11)))

    def test_reverse_sorted(self):
        self.check(list(range(15, -16, -1)))

    def test_duplicates(self):
        self.check([3, 1, 3, 1, 3, 1, 2, 2])
        self.check([0] * 9)

    def test_all_negative(self):
        self.check([-3, -1, -7, -2, INT_MIN])

    def test_extremes(self):
        self.check([INT_MAX, INT_MIN, 0, -1, 1, INT_MAX, INT_MIN])

    def test_odd_and_even_sizes(self):
        self.check([5, 4, 3, 2, 1])
        self.check([6, 5, 4, 3, 2, 1])

    def test_sorted_input_is_fast(self):
        """Early exit: a sorted array needs one pass (linear number of steps)."""
        n = 200
        buf = self.m.words(list(range(n)))
        self.m.call("bubble_sort", buf, n)
        steps_sorted = self.m.cpu.steps
        buf = self.m.words(list(range(n, 0, -1)))
        self.m.cpu.steps = 0
        self.m.call("bubble_sort", buf, n)
        self.assertLess(steps_sorted * 20, self.m.cpu.steps)

    def test_randomized(self):
        rng = random.Random(1789)
        for _ in range(50):
            n = rng.randint(0, 30)
            self.check([random_word(rng) for _ in range(n)])

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.output.split(), ["-9", "-1", "0", "2", "3", "3", "17", "2147483647"])


if __name__ == "__main__":
    unittest.main()
