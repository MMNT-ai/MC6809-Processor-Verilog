# 🖥️ MC6809 Processor in Verilog

### A Multi-Cycle Motorola MC6809 CPU Core — Decoder, Control FSM, Datapath, Register File, ALU & Effective-Address Unit

*A complete 8-bit CISC processor designed from scratch in synthesizable Verilog-2001, verified module-by-module and as a full system running a real program from memory.*

![Verilog](https://img.shields.io/badge/Verilog-2001-blue) ![CPU](https://img.shields.io/badge/CPU-MC6809-darkgreen) ![Testbenches](https://img.shields.io/badge/Testbenches-8-orange) ![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)

**Architecture** · **Modules** · **Verification** · **Repository Structure** · **Quick Start** · **Report**

---

## Architecture

The Motorola MC6809 is an advanced 8-bit CISC microprocessor: an 8-bit data bus, a 16-bit address bus addressing 64 KB of unified Von Neumann memory, internal 16-bit pointer arithmetic, and variable-length instructions (1–3 bytes) executed over multiple clock cycles under a central control FSM.

![MC6809 Block Diagram](assets/MC6809_Block_Diagram.png)

Key features implemented in this design:

- **Dual accumulators A and B**, concatenated as the 16-bit **D** register
- **Index registers X and Y**, stack pointers **U** (user) and **S** (system), program counter **PC**, direct-page register **DP**, and condition-code register **CC**
- **Five addressing modes**: inherent, immediate, direct, indexed, and extended
- **Multi-cycle execution** sequenced by a control FSM: fetch opcode → decode → fetch operand bytes → execute → memory/writeback
- **Unified RAM/ROM memory** loaded from `tb/program.hex`, with debug outputs exposing every programmer-visible register at the top level

![Control FSM](assets/FSM_Block_diagram.png)

---

## Modules

| File | Module | Role |
| --- | --- | --- |
| `rtl/decoder.v` | `decoder` | Instruction decoder: opcode + postbyte → ALU op, addressing mode, instruction length, register destination, branch/TFR control |
| `rtl/control.v` | `control_fsm` | Multi-cycle control FSM sequencing fetch, decode, operand fetch, execute, second memory byte, and writeback |
| `rtl/data_path.v` | `datapath` | Fetch registers (IR, byte1, byte2), bus multiplexers, address selection, next-PC logic |
| `rtl/register_file.v` | `reg_file` | A, B, X, Y, U, S, PC, DP, CC with synchronous update priority and TFR/EXG support |
| `rtl/alu.v` | `alu` | Combinational ALU operations with full condition-code flag generation (H, N, Z, V, C) |
| `rtl/ea_unit.v` | `ea_unit` | Effective-address calculation for direct, indexed (with offsets), and extended modes |
| `rtl/ram_rom.v` | `ram_rom` | Unified Von Neumann memory, initialized from `program.hex` |
| `rtl/mc6809_top.v` | `mc6809_top` | Structural top-level integration with postbyte lookahead and register debug outputs |

---

## Verification

Every module ships with its own self-checking testbench, plus a full-system testbench that runs the program in `tb/program.hex` end to end.

| Testbench | Covers |
| --- | --- |
| `tb/alu_tb.v` | ALU operations and flag generation against expected results |
| `tb/control_tb.v` | Control FSM state sequencing across instruction lengths and types |
| `tb/tb_decoder.v` | Opcode decoding across addressing modes |
| `tb/tb_ea_unit.v` | Effective-address computation |
| `tb/tbRegisterFile.v` | Register updates, TFR, and condition codes |
| `tb/tb_mem_datapath.v` | Memory + datapath integration |
| `tb/tb_demo.v` | Short demonstration program |
| `tb/tb_mc6809_top.v` | Full-system program execution with register checks |

![Full-System Testbench Results](assets/MC6809_tb_results.png)

| ALU | Decoder |
| --- | --- |
| ![ALU Results](assets/alu_tb_results.png) | ![Decoder Results](assets/decoder_tb_result.png) |

| Control FSM | Register File |
| --- | --- |
| ![Control Results](assets/control_tb_result.png) | ![Register File Results](assets/reg_file_tb.png) |

More waveform captures for the datapath, EA unit, and demo are in [`assets/`](assets/).

---

## Repository Structure

```
MC6809-Processor-Verilog/
├── README.md
├── LICENSE
├── rtl/          # Synthesizable design: decoder, control, datapath,
│                 #   register file, ALU, EA unit, memory, top level
├── tb/           # Self-checking testbenches + program.hex
├── assets/       # Block diagrams and simulation waveform captures
└── docs/         # Full project report (PDF + LaTeX source)
```

---

## Quick Start

Simulate the full system with Icarus Verilog (run from `tb/` so `program.hex` is found):

```bash
cd tb
iverilog -o mc6809_top.vvp ../rtl/*.v tb_mc6809_top.v
vvp mc6809_top.vvp
```

Or run any unit testbench the same way, for example the ALU:

```bash
cd tb
iverilog -o alu.vvp ../rtl/alu.v alu_tb.v
vvp alu.vvp
```

The design is plain Verilog-2001 and also opens directly in ModelSim/Questa: add the files in `rtl/` and the testbench you want from `tb/`, then run with `tb/` as the working directory.

---

## Report

The complete write-up — architecture, instruction set and RTL notation, per-module design, and verification results — is in [`docs/MC6809_Processor_Report.pdf`](docs/MC6809_Processor_Report.pdf).

## License

MIT — see [`LICENSE`](LICENSE).
---
## Mohamed Mostafa Nasr
Electronics & Communications Engineering student working across Analog IC Design, Verilog/RTL, DSP, Embedded/IoT, and AI.
- GitHub: [github.com/MMNT-ai](https://github.com/MMNT-ai)
- LinkedIn: [linkedin.com/in/mohamed-mostafa-0b732234a](https://www.linkedin.com/in/mohamed-mostafa-0b732234a)
