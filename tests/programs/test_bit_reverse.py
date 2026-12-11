"""Tests for programs/bits/bit_reverse.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/bits/bit_reverse.s"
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
    # Reverse the 32-character binary string.
    return int(format(to_u32(x), "032b")[::-1], 2)


class BitReverseTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, x):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("bit_reverse", x)

    def test_known_values(self):
        self.assertEqual(self.run_routine(0), 0)
        self.assertEqual(self.run_routine(MASK), MASK)
        self.assertEqual(self.run_routine(1), 0x80000000)
        self.assertEqual(self.run_routine(0x0000000F), 0xF0000000)
        self.assertEqual(self.run_routine(0x55555555), 0xAAAAAAAA)
        self.assertEqual(self.run_routine(0x12345678), 0x1E6A2C48)

    def test_every_single_bit(self):
        for k in range(32):
            self.assertEqual(self.run_routine(1 << k), 1 << (31 - k), f"bit {k}")

    def test_edge_values(self):
        for x in edge_values():
            self.assertEqual(self.run_routine(x), reference(x), f"{x:#010x}")

    def test_random_values_and_involution(self):
        for x in random_values(seed=31):
            r = self.run_routine(x)
            self.assertEqual(r, reference(x), f"{x:#010x}")
            self.assertEqual(self.run_routine(r), x, "reversing twice is the identity")

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(),
                         [str(to_s32(reference(1))), str(to_s32(reference(0xF)))])


if __name__ == "__main__":
    unittest.main()
