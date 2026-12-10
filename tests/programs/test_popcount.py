"""Tests for programs/bits/popcount.s (SWAR and Kernighan population count)."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/bits/popcount.s"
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
    out = [rng.getrandbits(32) for _ in range(n)]
    # Also words with a random number of bits set, to cover every count 0..32.
    for _ in range(n // 3):
        k = rng.randint(0, 32)
        out.append(sum(1 << i for i in rng.sample(range(32), k)))
    return out


def reference(x):
    return bin(to_u32(x)).count("1")


class PopcountTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def check(self, routine, x):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        self.assertEqual(self.m.call(routine, x), reference(x), f"{routine}({to_u32(x):#010x})")

    def test_known_values(self):
        for routine in ("popcount", "popcount_loop"):
            self.assertEqual(self.m.call(routine, 0), 0)
            self.assertEqual(self.m.call(routine, -1), 32)
            self.assertEqual(self.m.call(routine, 0x80000000), 1)
            self.assertEqual(self.m.call(routine, 0x7FFFFFFF), 31)
            self.assertEqual(self.m.call(routine, 0xAAAAAAAA), 16)

    def test_edge_values(self):
        for x in edge_values():
            self.check("popcount", x)
            self.check("popcount_loop", x)

    def test_random_values(self):
        for x in random_values(seed=2024):
            self.check("popcount", x)
            self.check("popcount_loop", x)

    def test_swar_is_branch_free(self):
        # The SWAR version executes the same number of instructions for every
        # input (no data-dependent loop), unlike Kernighan's loop.
        counts = set()
        for x in (0, 1, MASK, 0x12345678, 0x80000000):
            self.m.cpu.steps = 0
            self.m.call("popcount", x)
            counts.add(self.m.cpu.steps)
        self.assertEqual(len(counts), 1)

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(), [str(reference(0xF00F0001))] * 2)


if __name__ == "__main__":
    unittest.main()
