"""Tests for programs/arith/abs_value.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/arith/abs_value.s"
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


def reference(x):
    # Mathematical |x| of the signed value, then reduced to 32 bits
    # (|-2^31| = 2^31 becomes the pattern 0x80000000).
    return to_u32(abs(to_s32(x)))


class AbsValueTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.m = Machine(PATH)

    def run_routine(self, x):
        self.m.cpu.steps = 0  # the simulator's step budget is cumulative
        return self.m.call("abs_value", x)

    def test_known_values(self):
        self.assertEqual(self.run_routine(0), 0)
        self.assertEqual(self.run_routine(1), 1)
        self.assertEqual(self.run_routine(-1), 1)
        self.assertEqual(self.run_routine(0x7FFFFFFF), 0x7FFFFFFF)
        self.assertEqual(self.run_routine(-0x7FFFFFFF), 0x7FFFFFFF)
        self.assertEqual(self.run_routine(-1234), 1234)

    def test_int_min_wraps(self):
        # 2^31 read as unsigned is the right magnitude; as signed it wraps.
        result = self.run_routine(0x80000000)
        self.assertEqual(result, 2 ** 31)
        self.assertEqual(to_s32(result), -2 ** 31)

    def test_edge_values(self):
        for x in edge_values():
            self.assertEqual(self.run_routine(x), reference(x), f"{to_s32(x)}")
            self.assertEqual(self.run_routine(to_u32(-to_s32(x))), reference(x), "|-x| = |x|")

    def test_random_values(self):
        rng = random.Random(11)
        values = random_values(seed=12) + [to_u32(rng.randint(-5000, 5000)) for _ in range(100)]
        for x in values:
            self.assertEqual(self.run_routine(x), reference(x), f"{to_s32(x)}")

    def test_branch_free(self):
        counts = set()
        for x in (0, 5, -5, 0x80000000, 0x7FFFFFFF):
            self.m.cpu.steps = 0
            self.m.call("abs_value", x)
            counts.add(self.m.cpu.steps)
        self.assertEqual(len(counts), 1)

    def test_no_sub_and_no_branch_in_routine(self):
        # The header promises xor/add/shift only: check the routine's source.
        body = self.m.source.split("abs_value:", 1)[1].split("ret", 1)[0]
        mnemonics = [line.split("#")[0].split()[0] for line in body.splitlines()
                     if line.split("#")[0].strip()]
        self.assertEqual(mnemonics, ["srai", "xor", "andi", "add"])

    def test_demo_runs(self):
        cpu = run_program(PATH)
        self.assertEqual(cpu.exit_code, 0)
        self.assertEqual(cpu.output.split(),
                         [str(to_s32(reference(v))) for v in (-1234, 56, 0x80000000)])


if __name__ == "__main__":
    unittest.main()
