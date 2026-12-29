"""Tests for programs/control/count_occurrences.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/control/count_occurrences.s"


class CountOccurrencesTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, text, key, key_reg=None):
        """key_reg lets a test pass a value whose upper bits are garbage."""
        assert 0 not in text
        buf = self.m.bytes_(text + b"\x00" + bytes([key & 0xFF]) * 4)
        got = self.m.call("count_occurrences", buf, key if key_reg is None else key_reg)
        self.assertEqual(got, text.count(bytes([key & 0xFF])), (text, key))
        self.assertEqual(self.m.read_bytes(buf, len(text)), text)  # read-only

    def test_empty(self):
        self.check(b"", ord("a"))

    def test_basic(self):
        self.check(b"she sells sea shells by the sea shore", ord("s"))
        self.check(b"banana", ord("a"))
        self.check(b"banana", ord("b"))
        self.check(b"banana", ord("z"))

    def test_all_same(self):
        self.check(b"aaaaaaa", ord("a"))

    def test_case_sensitive(self):
        self.check(b"AaAaA", ord("a"))
        self.check(b"AaAaA", ord("A"))

    def test_nul_key_counts_nothing(self):
        self.check(b"abc", 0)

    def test_terminator_stops_the_scan(self):
        buf = self.m.bytes_(b"xx\x00xxxx\x00")
        self.assertEqual(self.m.call("count_occurrences", buf, ord("x")), 2)

    def test_key_upper_bits_ignored(self):
        self.check(b"ABBA", ord("A"), key_reg=0x100 | ord("A"))
        self.check(b"\xe9t\xe9", 0xE9, key_reg=-23)  # sign-extended 0xE9

    def test_high_bytes(self):
        self.check(bytes([0x80, 0xFF, 0x80, 0x7F]), 0x80)

    def test_randomized(self):
        rng = random.Random(404)
        alphabet = b"abcde \xe9\xff"
        for _ in range(60):
            n = rng.randint(0, 80)
            text = bytes(rng.choice(alphabet) for _ in range(n))
            self.check(text, rng.choice(alphabet))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.reg("s0"), 8)


if __name__ == "__main__":
    unittest.main()
