"""Tests for programs/arith/signed_overflow.s (sum, overflow flag, carry flag)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/signed_overflow.s"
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


def reference(a, b):
    """(sum mod 2^32, signed overflow, unsigned carry) from exact integer sums."""
    signed_sum = to_s32(a) + to_s32(b)
    unsigned_sum = to_u32(a) + to_u32(b)
    overflow = int(not (-2 ** 31 <= signed_sum <= 2 ** 31 - 1))
    carry = int(unsigned_sum >= 2 ** 32)
    return to_u32(unsigned_sum), overflow, carry


class SignedOverflowTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, a, b):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        self.m.call("add_overflow", a, b)
        return self.m.reg("a0"), self.m.reg("a1"), self.m.reg("a2")

    def check(self, a, b):
        self.assertEqual(self.run_routine(a, b), reference(a, b), f"{to_s32(a)} + {to_s32(b)}")

    def test_textbook_cases(self):
        self.assertEqual(self.run_routine(0x7FFFFFFF, 1), (0x80000000, 1, 0))
        self.assertEqual(self.run_routine(MASK, 1), (0, 0, 1))
        self.assertEqual(self.run_routine(0x80000000, 0x80000000), (0, 1, 1))
        self.assertEqual(self.run_routine(0x80000000, MASK), (0x7FFFFFFF, 1, 1))
        self.assertEqual(self.run_routine(5, -3), (2, 0, 1))
        self.assertEqual(self.run_routine(0, 0), (0, 0, 0))

    def test_mixed_signs_never_overflow(self):
        rng = random.Random(21)
        for _ in range(100):
            a = rng.randrange(0, 2 ** 31)
            b = rng.randrange(-2 ** 31, 0)
            self.assertEqual(self.run_routine(a, b)[1], 0)

    def test_edge_pairs(self):
        for a in PAIR_EDGES:
            for b in PAIR_EDGES:
                self.check(a, b)

    def test_random_pairs(self):
        for a, b in random_pairs(seed=22):
            self.check(a, b)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        expected = []
        for a, b in ((0x7FFFFFFF, 1), (MASK, 1)):
            s, v, c = reference(a, b)
            expected += [str(to_s32(s)), str(v), str(c)]
        self.assertEqual(cpu.output.split(), expected)


if __name__ == "__main__":
    unittest.main()
