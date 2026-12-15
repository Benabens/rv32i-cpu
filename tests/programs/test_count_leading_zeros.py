"""Tests for programs/bits/count_leading_zeros.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/bits/count_leading_zeros.s"
MASK = 0xFFFFFFFF


def edge_values():
    values = {0, 1, 2, 3, MASK, MASK - 1, 0x7FFFFFFF, 0x80000000, 0x80000001,
              0x55555555, 0xAAAAAAAA, 0x33333333, 0xCCCCCCCC, 0x0F0F0F0F,
              0xF0F0F0F0, 0x00FF00FF, 0xFF00FF00, 0x0000FFFF, 0xFFFF0000,
              0x12345678, 0xDEADBEEF}
    for k in range(32):
        values |= {1 << k, (1 << k) - 1, MASK ^ (1 << k)}
    return sorted(values)


def random_values(seed, n=300):
    rng = random.Random(seed)
    return [rng.getrandbits(32) for _ in range(n)]


def reference(x):
    return 32 - to_u32(x).bit_length()


class CountLeadingZerosTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, x):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("clz", x)

    def test_known_values(self):
        self.assertEqual(self.run_routine(0), 32)
        self.assertEqual(self.run_routine(1), 31)
        self.assertEqual(self.run_routine(MASK), 0)
        self.assertEqual(self.run_routine(0x80000000), 0)
        self.assertEqual(self.run_routine(0x7FFFFFFF), 1)
        self.assertEqual(self.run_routine(0x00010000), 15)

    def test_every_leading_one_position(self):
        rng = random.Random(5)
        for k in range(32):
            low = rng.getrandbits(k) if k else 0  # arbitrary bits below the leading 1
            x = (1 << k) | low
            self.assertEqual(self.run_routine(x), 31 - k, f"{x:#010x}")

    def test_edge_values(self):
        for x in edge_values():
            self.assertEqual(self.run_routine(x), reference(x), f"{x:#010x}")

    def test_random_values(self):
        rng = random.Random(55)
        # Shift random words right by random amounts so that every result
        # 0..32 is exercised, not just the small ones.
        values = [rng.getrandbits(32) >> rng.randrange(33) for _ in range(300)]
        for x in values + random_values(seed=56):
            self.assertEqual(self.run_routine(x), reference(x), f"{x:#010x}")

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(), [str(reference(v)) for v in (1, 0x00F00000, 0)])


if __name__ == "__main__":
    unittest.main()
