"""Tests for programs/arith/gcd.s (Euclid with a hand-written remainder)."""

import math
import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/gcd.s"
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


def fibonacci_pairs():
    a, b = 1, 1
    while b < 2 ** 32:
        yield b, a
        a, b = b, a + b


class GcdTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, name, a, b):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call(name, a, b)

    def check_gcd(self, a, b):
        a, b = to_u32(a), to_u32(b)
        self.assertEqual(self.run_routine("gcd", a, b), math.gcd(a, b), f"gcd({a}, {b})")

    def check_urem(self, n, d):
        n, d = to_u32(n), to_u32(d)
        self.assertEqual(self.run_routine("urem", n, d), n % d, f"{n} mod {d}")

    def test_known_values(self):
        self.assertEqual(self.run_routine("gcd", 1071, 462), 21)
        self.assertEqual(self.run_routine("gcd", 462, 1071), 21)
        self.assertEqual(self.run_routine("gcd", 0, 0), 0)
        self.assertEqual(self.run_routine("gcd", 0, 12), 12)
        self.assertEqual(self.run_routine("gcd", 12, 0), 12)
        self.assertEqual(self.run_routine("gcd", MASK, MASK), MASK)
        self.assertEqual(self.run_routine("gcd", 0x80000000, 0x40000000), 0x40000000)

    def test_fibonacci_worst_case(self):
        for a, b in fibonacci_pairs():
            self.check_gcd(a, b)

    def test_edge_pairs(self):
        for a in PAIR_EDGES:
            for b in PAIR_EDGES:
                self.check_gcd(a, b)

    def test_random_pairs(self):
        for a, b in random_pairs(seed=60):
            self.check_gcd(a, b)

    def test_pairs_with_large_common_factor(self):
        rng = random.Random(61)
        for _ in range(100):
            g = rng.randint(1, 2 ** 16)
            a = g * rng.randint(0, (2 ** 32 - 1) // g)
            b = g * rng.randint(0, (2 ** 32 - 1) // g)
            self.check_gcd(a, b)

    def test_urem_helper(self):
        for n in PAIR_EDGES:
            for d in PAIR_EDGES:
                if d:
                    self.check_urem(n, d)
        rng = random.Random(62)
        for _ in range(300):
            self.check_urem(rng.getrandbits(32), rng.getrandbits(rng.randint(1, 32)) or 1)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(),
                         [str(math.gcd(1071, 462)), str(math.gcd(2971215073, 1836311903))])


if __name__ == "__main__":
    unittest.main()
