# 8085 Soft Core with Hardware Multiply Instructions

An 8085-compatible soft-core processor implemented in Verilog HDL, extended with custom hardware multiplication instructions.

The original 8085 has no multiplication instruction, so multiplication had to be done in software with repeated addition. This design adds two new instructions, `MUL8` and `MUL16`, using undefined opcodes of the 8085. Both complete in 3 clock cycles.

B.Tech final-year project, Department of Electronics and Communication Engineering, KIET Group of Institutions, Ghaziabad.

## The idea

| Instruction | Opcode | Operation | Flags |
|---|---|---|---|
| `MUL8` | `0x08` | `HL = A × B` (unsigned 8×8 → 16) | Z, S, P from the 16-bit result; CY = 0 |
| `MUL16` | `0x28` | `HL = (BC × DE)[15:0]` (unsigned 16×16 → low 16 bits) | Z, S, P; CY = 1 if the product overflows 16 bits |

`0x08` and `0x28` are NOPs on a real 8085, so existing programs keep working — only this core understands the new instructions. The multiplier in `mul_unit.v` is combinational, so each instruction finishes in a single execute state.

## File layout

```
├── rtl/
│   ├── cpu_8085.v      # CPU: PC, IR, control FSM, datapath wiring
│   ├── alu.v           # 8-bit ALU + 8085 flags (ADD/ADC/SUB/ANA/XRA/ORA/CMP/INR/DCR)
│   ├── mul_unit.v      # Custom MUL8 / MUL16 multipliers (USE_MUL = 1 to enable, 0 for baseline)
│   ├── regfile.v       # A, B, C, D, E, H, L + flags, 16-bit pair access
│   ├── memory.v        # Memory, blank by design — loaded by each testbench
│   └── top_8085.v      # Top level: CPU + memory
├── tb/
│   ├── tb_user_program.v       # Run your own program (edit the USER PROGRAM section)
│   ├── tb_8085.v               # MUL demo with register dumps
│   ├── tb_8085_full.v          # Full 42-check verification suite
│   ├── tb_8085_full_adi.v      # Full suite + ADI checks
│   ├── tb_8085_full_mul_last.v # Full suite with MUL tests last
│   └── tb_mul_exhaustive.v     # Exhaustive / large-sample MUL testing
├── vivado_setup.tcl     # Creates the Vivado project and runs simulation
├── synth_cpu_only.tcl   # CPU-alone synthesis used for the numbers below
├── timing.xdc           # 10 ns clock constraint
└── README.md
```

## Supported instructions

`NOP, MVI r,d8, MOV r,r, LXI B/D/H,d16, ADD/ADC/SUB r, ADI d8, ANA/XRA/ORA/CMP r, INR/DCR r, JMP/JNZ/JZ, HLT` — plus the custom `MUL8` / `MUL16`.

This is an educational subset of the 8085 ISA, not the full instruction set. There is no stack, `CALL`/`RET`, or interrupt support yet.

## How the processor runs a program

Like a real 8085, this processor is CPU only. `memory.v` is blank by design — it holds no program and no predefined inputs. The program is written in the testbench, loaded into memory, and the CPU fetches it from `0000h` at power-on and runs it to `HLT`.

**Run your own program — `tb/tb_user_program.v`:**

Write your instructions in the marked USER PROGRAM section (one byte per line, assembly in comments), run the simulation, and read the register dump at the end. There are no pass/fail checks here — you verify the result by hand against your own calculation.

Example already in the file:

```
MVI A, A2h / MVI B, 10h / MUL8 / HLT   →   HL = 0A20h
```

**Verification program — `tb/tb_8085_full.v` / `tb/tb_8085.v`:**

The 107-byte program that exercises every supported instruction, kept as evidence for the paper. It covers MVI/MOV, ADD/ADC/SUB and flags, ANA/XRA/ORA/CMP, INR/DCR, LXI, JMP/JNZ/JZ, and MUL8/MUL16.

## How to run

### Icarus Verilog (free)

```bash
iverilog -o sim.vvp rtl/*.v tb/tb_8085_full.v
vvp sim.vvp
```

Expected result:

```
*** ALL 42 TESTS PASSED ***
```

Run your own program:

```bash
iverilog -o user.vvp rtl/cpu_8085.v rtl/alu.v rtl/mul_unit.v \
    rtl/regfile.v rtl/memory.v tb/tb_user_program.v
vvp user.vvp
```

### Vivado (2023.2)

Open Vivado, go to **Tools → Run Tcl Script**, and select `vivado_setup.tcl`. It creates project `cpu8085_mul`, adds all sources, and runs the behavioral simulation.

Or from a terminal in the project folder:

```bash
vivado -mode batch -source vivado_setup.tcl
```

For waveforms, expand `dut` in the Scope panel, add signals such as `pc`, `ir`, and `state` to the Wave Window, and re-run.

## Verification results

| Check | Result |
|---|---|
| Full suite (`tb_8085_full.v`) | **42/42 checks pass**, 233 cycles |
| MUL8 exhaustive | **65,536 / 65,536** input pairs pass |
| MUL16 | **10,049 cases pass** (10,000 fixed-seed random + 49 edge cases) |
| ADI | Implemented; verified separately (13/13 standalone, 45/45 with ADI added to the suite) |
| Lint | **0 warnings** — Verilator 5.020 `--lint-only -Wall` on `top_8085` and on `cpu_8085` alone |

Worked examples from the suite:

- MUL8: `0x12 × 0x10 = 0x0120` → HL = `0120h`
- MUL16: `0x3412 × 0x5678 = 0x11967470` → HL = `7470h`, CY = 1 (overflow)

## Synthesis results

CPU alone (`cpu_8085`, memory external, as on a real 8085). Vivado 2023.2, Artix-7 `xc7a35tcpg236-1`, 10 ns clock constraint.

| Resource | Baseline (stock 8085) | With MUL8/MUL16 | Overhead |
|---|---:|---:|---|
| Slice LUTs | 229 | 339 | **+110 (+48.0%)** |
| Slice registers (FFs) | 188 | 188 | 0 |
| DSP48E1 | 0 | 1 | +1 |
| Block RAM | 0 | 0 | 0 |
| WNS @ 10 ns | +1.048 ns | +1.016 ns | — |
| Fmax (est.) | ~111.7 MHz | ~111.3 MHz | ~−0.4% |
| Power (routed, vectorless) | 0.071 W | 0.072 W | +0.001 W |

The multiplier costs area, not speed: the critical path in both configurations is IR → ALU → regfile flag input (~8.8 ns), not the multiplier. The multiplier itself is combinational, so it adds zero flip-flops, and Vivado maps the 16×16 multiply onto one DSP48E1 hard block. Power is quoted at 0.001 W resolution with low confidence (vectorless, no activity specified for the memory data input), so the +0.001 W difference is not a measurable increase.

To reproduce the baseline, set `parameter USE_MUL = 0` in `rtl/mul_unit.v`, re-run synthesis, and set it back to `1`.

## Speedup vs software multiply

Both new instructions take **3 clock cycles** (fetch + 1 execute state). The software comparison below uses repeated addition written with only the instructions this core implements, so it is a comparison on identical hardware — a richer instruction subset would give faster software.

| Case | Software cycles | MUL cycles | Speedup |
|---|---|---|---|
| MUL8, multiplier = 1 | 46 | 3 | 15× |
| MUL8, multiplier = 16 | 421 | 3 | 140× |
| MUL8, multiplier = 128 | 3,221 | 3 | 1,074× |
| MUL8, multiplier = 255 (worst case) | 6,396 | 3 | 2,132× |
| MUL16, DE = 0x00FF | ~6,400 | 3 | ~2,100× |
| MUL16, DE = 0xFFFF (worst case) | 1,640,174 | 3 | ~546,700× |

Software cost grows with the operand (25 cycles per unit of the multiplier for MUL8). Hardware cost does not — it is always 3 cycles.

## Limitations

- Educational instruction subset only (no stack, `CALL`/`RET`, or interrupts).
- Multi-cycle, non-pipelined core; the 3-cycle figure is for this implementation, not the original Intel 8085 timing.
- Verified in simulation only — no FPGA board was available, so there is no on-board test. FPGA timing and power above are synthesis estimates.
- The software baselines above use only this core's restricted instruction subset; say so when quoting them.

## Authors

- Masum Kumar
- Shaurya Vardhan Singh
- Shivendra Singh
- Tanmay Mishra
## References

- R. S. Gaonkar, *Microprocessor Architecture, Programming, and Applications with the 8085*
- Intel MCS-80/85 Family User's Manual (opcode map)
