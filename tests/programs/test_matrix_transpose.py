"""Tests for programs/memory/matrix_transpose.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/matrix_transpose.s"
INT_MIN, INT_MAX = -(2**31), 2**31 - 1
GUARD = 0x5EA1C0DE
FILL = 0x0BADF00D


def reference(rows, r, c):
    """Flattened (row-major) transpose of an r x c matrix."""
    t = [[rows[i][j] for i in range(r)] for j in range(c)]
    return [v for row in t for v in row]


class MatrixTransposeTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, rows, r, c):
        flat = [v for row in rows for v in row]
        src = self.m.words(flat + [GUARD])
        dst = self.m.words([FILL] * (r * c) + [GUARD])
        self.m.call("matrix_transpose", src, dst, r, c)
        self.assertEqual(self.m.read_words(dst, r * c), reference(rows, r, c), (r, c, rows))
        self.assertEqual(self.m.read_words(dst.address + 4 * r * c, 1, signed=False), [GUARD])
        self.assertEqual(self.m.read_words(src, r * c), flat)  # source untouched

    def matrix(self, rng, r, c):
        return [[rng.randint(INT_MIN, INT_MAX) for _ in range(c)] for _ in range(r)]

    def test_empty_dimensions(self):
        self.check([], 0, 0)
        self.check([], 0, 4)
        self.check([[], [], []], 3, 0)

    def test_1x1(self):
        self.check([[INT_MIN]], 1, 1)

    def test_row_and_column_vectors(self):
        self.check([[1, 2, 3, 4, 5]], 1, 5)
        self.check([[1], [2], [3], [4], [5]], 5, 1)

    def test_square(self):
        self.check([[1, 2, 3], [4, 5, 6], [7, 8, 9]], 3, 3)

    def test_rectangular(self):
        self.check([[1, 2, 3], [4, 5, 6]], 2, 3)
        self.check([[1, 2], [3, 4], [5, 6]], 3, 2)

    def test_extremes(self):
        self.check([[INT_MIN, INT_MAX], [-1, 0]], 2, 2)

    def test_double_transpose_is_identity(self):
        rng = random.Random(5)
        rows = self.matrix(rng, 4, 6)
        src = self.m.words([v for row in rows for v in row])
        mid = self.m.space(4 * 24)
        back = self.m.space(4 * 24)
        self.m.call("matrix_transpose", src, mid, 4, 6)
        self.m.call("matrix_transpose", mid, back, 6, 4)
        self.assertEqual(self.m.read_words(back, 24), [v for row in rows for v in row])

    def test_randomized(self):
        rng = random.Random(1234)
        for _ in range(40):
            r, c = rng.randint(1, 8), rng.randint(1, 8)
            self.check(self.matrix(rng, r, c), r, c)

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual([cpu.reg(f"s{i}") for i in range(6)], [1, 4, 2, 5, 3, 6])


if __name__ == "__main__":
    unittest.main()
