"""Hardware tests: co-simulate the Verilog processor against rvsim.

Runs a representative subset of the co-simulation (sim/run_all.py runs the
whole suite) on both processor cores: a selection of the demo programs,
every directed test and a batch of random instruction streams.  It also
checks that the comparison does catch a bug, by co-simulating deliberately
broken copies of the RTL, and that the multicycle core takes the documented
number of cycles for each instruction class.

Skipped, with a message, when Icarus Verilog is not installed.
"""

import re
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPO / "sim"))

from cosim import RTL_DIR, compile_testbench, cosimulate, find_tool  # noqa: E402
from directed_tests import DIRECTED, MAX_STEPS  # noqa: E402
from random_programs import generate  # noqa: E402

HAVE_IVERILOG = find_tool("iverilog") is not None and find_tool("vvp") is not None

PROGRAMS = [
    "arith/divide.s", "arith/add64.s", "bits/byte_swap.s", "bits/rotate.s",
    "control/bubble_sort.s", "control/binary_search.s",
    "functions/hanoi.s", "functions/factorial_recursive.s", "functions/sum_digits.s",
    "memory/memcpy.s", "memory/strrev.s", "memory/to_upper.s", "memory/matrix_transpose.s",
]
RANDOM_SEEDS = range(1000, 1040)


@unittest.skipUnless(HAVE_IVERILOG, "Icarus Verilog (iverilog, vvp) not found: hardware co-simulation skipped")
class CosimTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory(prefix="test_cosim_")
        cls.vvp = compile_testbench(Path(cls.tmp.name) / "tb.vvp")

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def check(self, name: str, source: str, max_steps: int = 1_000_000) -> None:
        workdir = Path(self.tmp.name) / re.sub(r"[^A-Za-z0-9_.-]+", "_", name)
        result = cosimulate(source, workdir, self.vvp, max_steps)
        self.assertTrue(result.ok, f"{name}:\n{result.message}")

    def test_demo_programs(self):
        for rel in PROGRAMS:
            with self.subTest(program=rel):
                self.check(rel, (REPO / "programs" / rel).read_text(encoding="utf-8"))

    def test_directed(self):
        for name, source in DIRECTED.items():
            with self.subTest(test=name):
                self.check(name, source, MAX_STEPS.get(name, 1_000_000))

    def test_random_instruction_streams(self):
        for seed in RANDOM_SEEDS:
            with self.subTest(seed=seed):
                self.check(f"random{seed}", generate(seed))

    def test_single_cycle_cpi_is_one(self):
        workdir = Path(self.tmp.name) / "cpi_single"
        result = cosimulate((REPO / "programs" / "memory/memcpy.s").read_text(encoding="utf-8"),
                            workdir, self.vvp)
        self.assertTrue(result.ok, result.message)
        self.assertEqual(result.cycles, result.instructions)

    def test_a_hardware_bug_is_detected(self):
        # sltu wired as a signed comparison: 0 <u 0xFFFFFFFF but not 0 <s -1.
        broken = Path(self.tmp.name) / "broken_rtl"
        shutil.copytree(RTL_DIR, broken)
        alu = broken / "alu.v"
        alu.write_text(alu.read_text().replace(
            "`ALU_SLTU: result = {31'd0, a < b};",
            "`ALU_SLTU: result = {31'd0, a_signed < b_signed};"))
        vvp = compile_testbench(Path(self.tmp.name) / "broken.vvp", broken)
        source = "li t0, 0\nli t1, -1\nsltu t2, t0, t1\naddi t3, t2, 5\n"
        result = cosimulate(source, Path(self.tmp.name) / "broken_run", vvp)
        self.assertFalse(result.ok)
        self.assertIn("first divergence at retired instruction #2", result.message)
        self.assertIn("sltu t2, t0, t1", result.message)
        self.assertIn("x7=00000001", result.message)   # rvsim
        self.assertIn("x7=00000000", result.message)   # broken hardware


# The multicycle core is slower to simulate (about four cycles per
# instruction), so it runs a smaller but still representative subset.
MULTI_PROGRAMS = [
    "arith/divide.s", "bits/rotate.s", "control/bubble_sort.s",
    "functions/hanoi.s", "functions/factorial_recursive.s",
    "memory/memcpy.s", "memory/strrev.s",
]
MULTI_RANDOM_SEEDS = range(3000, 3020)

# One instruction of each class, with its expected multicycle latency.
CYCLE_PROGRAM = """
        lui   t0, 0x10000       # ALU class    4
        lw    t1, 0(t0)         # load         5
        sw    t1, 4(t0)         # store        4
        beq   x0, x0, taken     # branch taken 3
    taken:
        bne   x0, x0, taken     # not taken    3
        jal   ra, function      # jal          3
        fence                   # fence        2
        ebreak                  # ebreak       2
    function:
        jalr  x0, 0(ra)         # jalr         4
"""
CYCLE_PROGRAM_CYCLES = 4 + 5 + 4 + 3 + 3 + 3 + 4 + 2 + 2


@unittest.skipUnless(HAVE_IVERILOG, "Icarus Verilog (iverilog, vvp) not found: hardware co-simulation skipped")
class MultiCycleCosimTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory(prefix="test_cosim_multi_")
        cls.vvp = compile_testbench(Path(cls.tmp.name) / "tb_multi.vvp", core="multi")

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def check(self, name: str, source: str, max_steps: int = 1_000_000):
        workdir = Path(self.tmp.name) / re.sub(r"[^A-Za-z0-9_.-]+", "_", name)
        result = cosimulate(source, workdir, self.vvp, max_steps)
        self.assertTrue(result.ok, f"{name} (multicycle core):\n{result.message}")
        return result

    def test_demo_programs(self):
        for rel in MULTI_PROGRAMS:
            with self.subTest(program=rel):
                result = self.check(rel, (REPO / "programs" / rel).read_text(encoding="utf-8"))
                # Every instruction takes between 2 and 5 cycles.
                self.assertGreaterEqual(result.cycles, 2 * result.instructions)
                self.assertLessEqual(result.cycles, 5 * result.instructions)

    def test_directed(self):
        for name, source in DIRECTED.items():
            with self.subTest(test=name):
                self.check(name, source, MAX_STEPS.get(name, 1_000_000))

    def test_random_instruction_streams(self):
        for seed in MULTI_RANDOM_SEEDS:
            with self.subTest(seed=seed):
                self.check(f"random{seed}", generate(seed))

    def test_cycles_per_instruction_class(self):
        result = self.check("cycle_classes", CYCLE_PROGRAM)
        self.assertEqual(result.end, "HALT ebreak")
        self.assertEqual(result.instructions, 9)
        self.assertEqual(result.cycles, CYCLE_PROGRAM_CYCLES)

    def test_a_state_machine_bug_is_detected(self):
        # Loads return to FETCH after MEMORY, skipping WRITEBACK: the load
        # retires without writing its destination register.
        broken = Path(self.tmp.name) / "broken_fsm_rtl"
        shutil.copytree(RTL_DIR, broken)
        fsm = broken / "multicycle_control.v"
        text = fsm.read_text()
        anchor = """                if (is_load)
                    next_state = S_WRITEBACK;"""
        self.assertEqual(text.count(anchor), 1)
        fsm.write_text(text.replace(anchor, anchor.replace("S_WRITEBACK", "S_FETCH")))
        vvp = compile_testbench(Path(self.tmp.name) / "broken_multi.vvp", broken, core="multi")
        source = ".data\nv: .word 77\n.text\nla t0, v\nlw t1, 0(t0)\naddi t2, t1, 1\n"
        result = cosimulate(source, Path(self.tmp.name) / "broken_multi_run", vvp)
        self.assertFalse(result.ok)
        self.assertIn("first divergence at retired instruction #2", result.message)
        self.assertIn("lw t1, 0(t0)", result.message)
        self.assertIn("x6=0000004d", result.message)   # rvsim


if __name__ == "__main__":
    unittest.main()
