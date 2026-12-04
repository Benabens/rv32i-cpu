"""Tests for programs/memory/strrev.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/strrev.s"
TAIL = b"GUARD"


class StrrevTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, text, offset=0):
        assert 0 not in text
        head = b"<" * offset
        buf = self.m.bytes_(head + text + b"\x00" + TAIL)
        s = buf.address + offset
        ret = self.m.call("strrev", s)
        self.assertEqual(ret, s)
        self.assertEqual(self.m.read_bytes(s, len(text) + 1), text[::-1] + b"\x00", text)
        # bytes before the string and after its terminator are untouched
        self.assertEqual(self.m.read_bytes(buf, offset), head)
        self.assertEqual(self.m.read_bytes(s + len(text) + 1, len(TAIL)), TAIL)

    def test_empty(self):
        self.check(b"")

    def test_single(self):
        self.check(b"z")

    def test_two(self):
        self.check(b"ab")

    def test_odd_and_even(self):
        self.check(b"abc")
        self.check(b"abcd")
        self.check(b"RISC-V")
        self.check(b"stressed")

    def test_palindrome(self):
        self.check(b"racecar")

    def test_high_bytes(self):
        self.check(b"\x80\x81\xfe\xff")

    def test_unaligned(self):
        for off in range(1, 4):
            self.check(b"hello world", off)

    def test_twice_is_identity(self):
        buf = self.m.bytes_(b"Digital Systems\x00")
        self.m.call("strrev", buf)
        self.m.call("strrev", buf)
        self.assertEqual(self.m.read_cstring(buf), b"Digital Systems")

    def test_randomized(self):
        rng = random.Random(8)
        for _ in range(50):
            n = rng.randint(0, 60)
            self.check(bytes(rng.randint(1, 255) for _ in range(n)), rng.randrange(4))

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.output, "V-CSIR ?stressed desserts")


if __name__ == "__main__":
    unittest.main()
