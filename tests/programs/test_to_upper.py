"""Tests for programs/memory/to_upper.s."""

import random
import unittest

from tests.programs.harness import Machine, run_program, to_s32, to_u32

PATH = "programs/memory/to_upper.s"
TAIL = b"abcz"  # lower-case on purpose: it must NOT be converted


def reference(text):
    """(converted bytes, number of changed letters), byte by byte."""
    out = bytearray()
    changed = 0
    for b in text:
        if ord("a") <= b <= ord("z"):
            out.append(b - 32)
            changed += 1
        else:
            out.append(b)
    return bytes(out), changed


class ToUpperTest(unittest.TestCase):
    def setUp(self):
        self.m = Machine(PATH)

    def check(self, text):
        assert 0 not in text
        buf = self.m.bytes_(text + b"\x00" + TAIL)
        count = self.m.call("to_upper", buf)
        expected, changed = reference(text)
        self.assertEqual(self.m.read_bytes(buf, len(text) + 1), expected + b"\x00", text)
        self.assertEqual(count, changed)
        self.assertEqual(self.m.read_bytes(buf.address + len(text) + 1, len(TAIL)), TAIL)

    def test_empty(self):
        self.check(b"")

    def test_letters(self):
        self.check(b"hello")
        self.check(b"HELLO")
        self.check(b"Hello, World!")

    def test_boundaries(self):
        # the characters just outside 'a'..'z' must not change
        self.check(b"`az{")
        self.check(b"@AZ[")
        self.check(bytes(range(1, 256)))     # every non-NUL byte once

    def test_python_reference_agrees_with_str_upper(self):
        sample = b"cs-173: fundamentals of digital systems"
        self.assertEqual(reference(sample)[0], sample.decode().upper().encode())

    def test_randomized(self):
        rng = random.Random(65)
        for _ in range(50):
            n = rng.randint(0, 60)
            if rng.random() < 0.5:
                text = bytes(rng.randint(1, 255) for _ in range(n))
            else:
                text = bytes(rng.choice(b"abcxyzABCXYZ019 .,{}`@[]") for _ in range(n))
            self.check(text)

    def test_demo_program_terminates(self):
        cpu = run_program(PATH)
        self.assertTrue(cpu.halted)
        self.assertEqual(cpu.output, "HELLO, CS-173 {RISC-V}!")
        self.assertEqual(cpu.reg("s0"), 11)


if __name__ == "__main__":
    unittest.main()
