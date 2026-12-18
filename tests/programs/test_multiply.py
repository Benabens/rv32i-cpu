"""Tests for programs/arith/multiply.s (shift-and-add multiplication)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/multiply.s"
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
    # Exact product of the SIGNED values, reduced modulo 2^32.
    return to_u32(to_s32(a) * to_s32(b))


class MultiplyTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, a, b):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("multiply", a, b)

    def check(self, a, b):
        result = self.run_routine(a, b)
        self.assertEqual(result, reference(a, b), f"{to_s32(a)} * {to_s32(b)}")
        # Same bits as the unsigned product modulo 2^32
        self.assertEqual(result, (to_u32(a) * to_u32(b)) % 2 ** 32)

    def test_known_values(self):
        self.assertEqual(self.run_routine(1234, 5678), 7006652)
        self.assertEqual(to_s32(self.run_routine(-7, 6)), -42)
        self.assertEqual(to_s32(self.run_routine(-7, -6)), 42)
        self.assertEqual(self.run_routine(0, MASK), 0)
        self.assertEqual(self.run_routine(MASK, MASK), 1)          # (-1) * (-1)
        self.assertEqual(self.run_routine(0x80000000, MASK), 0x80000000)  # wraps
        self.assertEqual(self.run_routine(0x10000, 0x10000), 0)    # 2^32 mod 2^32

    def test_powers_of_two_are_shifts(self):
        rng = random.Random(40)
        for k in range(32):
            x = rng.getrandbits(32)
            self.assertEqual(self.run_routine(x, 1 << k), (x << k) & MASK)

    def test_edge_pairs(self):
        for a in PAIR_EDGES:
            for b in PAIR_EDGES:
                self.check(a, b)

    def test_edge_values_times_random(self):
        rng = random.Random(41)
        for x in edge_values():
            self.check(x, rng.getrandbits(32))

    def test_random_pairs(self):
        for a, b in random_pairs(seed=42):
            self.check(a, b)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(), [str(1234 * 5678), str(-7 * 6)])


if __name__ == "__main__":
    unittest.main()
