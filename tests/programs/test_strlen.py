"""Tests for programs/memory/strlen.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/strlen.s"


def random_text(rng, n):
    """Random non-NUL bytes, including bytes >= 0x80."""
    return bytes(rng.randint(1, 255) for _ in range(n))


class StrlenTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, text, offset=0):
        assert 0 not in text
        buf = self.m.bytes_(b"#" * offset + text + b"\x00" + b"tail")
        got = self.m.call("strlen", buf.address + offset)
        self.assertEqual(got, len(text), text)

    def test_empty(self):
        self.check(b"")

    def test_single(self):
        self.check(b"x")

    def test_words(self):
        self.check(b"hello")
        self.check(b"Fundamentals of Digital Systems")

    def test_high_bytes(self):
        self.check("été à l'EPFL".encode("utf-8"))
        self.check(b"\x80\xff\xfe")

    def test_unaligned_start(self):
        for off in range(1, 4):
            self.check(b"abcdef", off)

    def test_stops_at_first_nul(self):
        buf = self.m.bytes_(b"abc\x00def\x00")
        self.assertEqual(self.m.call("strlen", buf), 3)

    def test_long(self):
        self.check(b"a" * 1000)

    def test_randomized(self):
        rng = random.Random(31)
        for _ in range(50):
            self.check(random_text(rng, rng.randint(0, 80)), rng.randrange(4))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.reg("s0"), 31)


if __name__ == "__main__":
    unittest.main()
