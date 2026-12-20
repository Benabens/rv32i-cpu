"""Tests for programs/arith/isqrt.s (floor of the square root)."""

import math
import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/isqrt.s"
MASK = 0xFFFFFFFF


def edge_values():
    values = {0, 1, 2, 3, MASK, MASK - 1, 0x7FFFFFFF, 0x80000000, 0x80000001,
              0x55555555, 0xAAAAAAAA, 0x33333333, 0xCCCCCCCC, 0x0F0F0F0F,
              0xF0F0F0F0, 0x00FF00FF, 0xFF00FF00, 0x0000FFFF, 0xFFFF0000,
              0x12345678, 0xDEADBEEF}
    for k in range(32):
        values |= {1 << k, (1 << k) - 1, MASK ^ (1 << k)}
    return sorted(values)


# Smaller set for operations with two operands (all pairs are tested).
PAIR_EDGES = [0, 1, 2, 3, 7, MASK, MASK - 1, 0x7FFFFFFF, 0x7FFFFFFE, 0x80000000,
              0x80000001, 0x55555555, 0xAAAAAAAA, 0x0000FFFF, 0x00010000, 0xFFFF0000,
              0x12345678, 0xDEADBEEF]


def random_values(seed, n=300):
    rng = random.Random(seed)
    return [rng.getrandbits(32) for _ in range(n)]


def random_pairs(seed, n=300):
    rng = random.Random(seed)
    pairs = []
    for i in range(n):
        if i % 3 == 0:  # mix in small magnitudes, where bugs are easiest to read
            pairs.append((to_u32(rng.randint(-1000, 1000)), to_u32(rng.randint(-1000, 1000))))
        else:
            pairs.append((rng.getrandbits(32), rng.getrandbits(32)))
    return pairs


def reference(n):
    return math.isqrt(to_u32(n))


class IsqrtTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, n):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("isqrt", n)

    def check(self, n):
        r = self.run_routine(n)
        self.assertEqual(r, reference(n), f"isqrt({to_u32(n)})")
        self.assertTrue(r * r <= to_u32(n) < (r + 1) * (r + 1))

    def test_small_values_exhaustive(self):
        for n in range(1100):
            self.check(n)

    def test_known_values(self):
        self.assertEqual(self.run_routine(0), 0)
        self.assertEqual(self.run_routine(1), 1)
        self.assertEqual(self.run_routine(1000000), 1000)
        self.assertEqual(self.run_routine(MASK), 65535)
        self.assertEqual(self.run_routine(0x80000000), 46340)
        self.assertEqual(self.run_routine(0x7FFFFFFF), 46340)

    def test_perfect_squares_and_neighbours(self):
        rng = random.Random(70)
        roots = [0, 1, 2, 255, 256, 46340, 46341, 65534, 65535] + \
                [rng.randrange(65536) for _ in range(100)]
        for r in roots:
            sq = r * r
            for n in (sq - 1, sq, sq + 1, sq + 2 * r):  # sq + 2r = (r+1)^2 - 1
                if 0 <= n <= MASK:
                    self.check(n)

    def test_edge_values(self):
        for x in edge_values():
            self.check(x)

    def test_random_values(self):
        for x in random_values(seed=71):
            self.check(x)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(), [str(reference(v)) for v in (1000000, 99, MASK)])


if __name__ == "__main__":
    unittest.main()
