"""Tests for programs/memory/matrix_max.s (row-major, R >= 1, C >= 1)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/matrix_max.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE


def reference(rows):
    """(max, row, col) of the first occurrence in row-major order."""
    best = max(max(r) for r in rows)
    for i, r in enumerate(rows):
        if best in r:
            return best, i, r.index(best)


def random_matrix(rng, r, c, lo=INT_MIN, hi=INT_MAX):
    return [[rng.randint(lo, hi) for _ in range(c)] for _ in range(r)]


class MatrixMaxTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, rows):
        r, c = len(rows), len(rows[0])
        flat = [v for row in rows for v in row]
        buf = self.m.words(flat + [GUARD])
        value = to_s32(self.m.call("matrix_max", buf, r, c))
        got = (value, self.m.reg("a1"), self.m.reg("a2"))
        self.assertEqual(got, reference(rows), rows)
        self.assertEqual(self.m.read_words(buf, r * c + 1, signed=False)[-1], GUARD)

    def test_1x1(self):
        self.check([[INT_MIN]])
        self.check([[5]])

    def test_row_vector(self):
        self.check([[3, 9, -1, 9, 2]])

    def test_column_vector(self):
        self.check([[3], [9], [-1], [9], [2]])

    def test_all_negative(self):
        self.check([[-5, -3], [-9, -2], [-7, -8]])

    def test_extremes(self):
        self.check([[INT_MIN, INT_MIN], [INT_MIN, INT_MAX]])
        self.check([[INT_MAX, 0], [0, INT_MAX]])
        self.check([[-1, 1]])  # signed comparison

    def test_first_occurrence(self):
        self.check([[1, 1], [1, 1]])
        self.check([[0, 4, 0], [4, 0, 4]])
        self.check([[3, -8, 15, 0], [-1, 7, 42, 9], [42, 4, -6, 11]])

    def test_randomized(self):
        rng = random.Random(99)
        for _ in range(50):
            r, c = rng.randint(1, 7), rng.randint(1, 7)
            # small range on half the cases to create many ties
            if rng.random() < 0.5:
                self.check(random_matrix(rng, r, c, -3, 3))
            else:
                self.check(random_matrix(rng, r, c))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual((cpu.reg("s0"), cpu.reg("s1"), cpu.reg("s2")), (42, 1, 2))


if __name__ == "__main__":
    unittest.main()
