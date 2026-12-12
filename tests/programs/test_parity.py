"""Tests for programs/bits/parity.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/bits/parity.s"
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
    return bin(to_u32(x)).count("1") % 2


class ParityTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, x):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("parity", x)

    def test_known_values(self):
        self.assertEqual(self.run_routine(0), 0)
        self.assertEqual(self.run_routine(1), 1)
        self.assertEqual(self.run_routine(MASK), 0)
        self.assertEqual(self.run_routine(0x80000000), 1)
        self.assertEqual(self.run_routine(0x7FFFFFFF), 1)
        self.assertEqual(self.run_routine(0b1011), 1)

    def test_edge_values(self):
        for x in edge_values():
            self.assertEqual(self.run_routine(x), reference(x), f"{x:#010x}")

    def test_random_values(self):
        for x in random_values(seed=7):
            self.assertEqual(self.run_routine(x), reference(x), f"{x:#010x}")

    def test_flipping_one_bit_flips_parity(self):
        rng = random.Random(77)
        for _ in range(100):
            x = rng.getrandbits(32)
            k = rng.randrange(32)
            self.assertEqual(self.run_routine(x) ^ self.run_routine(x ^ (1 << k)), 1)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(), [str(reference(0b1011)), str(reference(MASK))])


if __name__ == "__main__":
    unittest.main()
