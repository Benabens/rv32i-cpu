"""Tests for programs/arith/fixed_point_mul.s (signed Q16.16 multiply)."""

import math
from fractions import Fraction
import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/fixed_point_mul.s"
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

ONE = 1 << 16


def to_real(word):
    """Exact rational value of a Q16.16 word."""
    return Fraction(to_s32(word), ONE)


def from_real(x):
    """Q16.16 word of a real that is exactly representable."""
    raw = x * ONE
    assert raw.denominator == 1
    return to_u32(int(raw))


def reference(a, b):
    """(result word, overflow) computed with exact rational arithmetic.

    The exact product x*y is converted to Q16.16 by rounding toward minus
    infinity (floor), as documented in fixed_point_mul.s. Overflow means
    the rounded value lies outside the Q16.16 range; the word then wraps
    modulo 2^32.
    """
    exact = to_real(a) * to_real(b)
    raw = math.floor(exact * ONE)
    overflow = int(not (-2 ** 31 <= raw <= 2 ** 31 - 1))
    return to_u32(raw), overflow


class FixedPointMulTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, a, b):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        self.m.call("fxmul", a, b)
        return self.m.reg("a0"), self.m.reg("a1")

    def check(self, a, b):
        self.assertEqual(self.run_routine(a, b), reference(a, b),
                         f"{float(to_real(a))} * {float(to_real(b))}")

    def test_exact_products(self):
        cases = [(Fraction(3, 2), Fraction(9, 4), Fraction(27, 8)),
                 (Fraction(-3, 2), Fraction(2), Fraction(-3)),
                 (Fraction(-1), Fraction(-1), Fraction(1)),
                 (Fraction(1), Fraction(12345, 65536), Fraction(12345, 65536)),
                 (Fraction(0), Fraction(-32768), Fraction(0)),
                 (Fraction(-32768), Fraction(1), Fraction(-32768)),
                 (Fraction(181), Fraction(181), Fraction(32761))]
        for x, y, p in cases:
            self.assertEqual(self.run_routine(from_real(x), from_real(y)), (from_real(p), 0),
                             f"{x} * {y}")

    def test_rounding_is_toward_minus_infinity(self):
        lsb = 1  # the word 0x00000001 is 2^-16
        # 1.5 * 2^-16 = 1.5 LSB -> 1 LSB ; -1.5 * 2^-16 = -1.5 LSB -> -2 LSB
        self.assertEqual(self.run_routine(from_real(Fraction(3, 2)), lsb), (1, 0))
        self.assertEqual(self.run_routine(from_real(Fraction(-3, 2)), lsb), (to_u32(-2), 0))
        # 2^-16 * 2^-16 = 2^-32 rounds down to 0; its negative rounds to -2^-16
        self.assertEqual(self.run_routine(lsb, lsb), (0, 0))
        self.assertEqual(self.run_routine(to_u32(-1), lsb), (to_u32(-1), 0))
        # Never above the exact product, and less than one LSB below it.
        rng = random.Random(80)
        for _ in range(200):
            a, b = rng.getrandbits(24), to_u32(rng.randint(-2 ** 23, 2 ** 23))
            word, ovf = self.run_routine(a, b)
            if not ovf:
                err = to_real(a) * to_real(b) - to_real(word)
                self.assertTrue(0 <= err < Fraction(1, ONE))

    def test_overflow_flag(self):
        self.assertEqual(self.run_routine(from_real(200), from_real(200))[1], 1)
        self.assertEqual(self.run_routine(from_real(-200), from_real(200))[1], 1)
        self.assertEqual(self.run_routine(0x80000000, 0x80000000)[1], 1)  # (-32768)^2
        self.assertEqual(self.run_routine(0x80000000, from_real(-1))[1], 1)  # +32768
        self.assertEqual(self.run_routine(0x80000000, from_real(1))[1], 0)  # -32768 fits
        self.assertEqual(self.run_routine(from_real(181), from_real(181))[1], 0)
        self.assertEqual(self.run_routine(from_real(182), from_real(181))[1], 1)  # 32942

    def test_edge_pairs(self):
        for a in PAIR_EDGES:
            for b in PAIR_EDGES:
                self.check(a, b)

    def test_edge_values_times_random(self):
        rng = random.Random(81)
        for x in edge_values():
            self.check(x, rng.getrandbits(32))
            self.check(x, to_u32(rng.randint(-4 * ONE, 4 * ONE)))

    def test_random_pairs(self):
        for a, b in random_pairs(seed=82):
            self.check(a, b)
        # Values in a realistic range (|x| < 128) where products do not overflow
        rng = random.Random(83)
        for _ in range(300):
            a = to_u32(rng.randint(-128 * ONE, 128 * ONE))
            b = to_u32(rng.randint(-128 * ONE, 128 * ONE))
            self.check(a, b)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        r1, _ = reference(from_real(Fraction(3, 2)), from_real(Fraction(9, 4)))
        r2, _ = reference(from_real(Fraction(-3, 2)), from_real(2))
        _, o3 = reference(from_real(200), from_real(200))
        self.assertEqual(cpu.output.split(), [str(to_s32(r1)), str(to_s32(r2)), str(o3)])


if __name__ == "__main__":
    unittest.main()
