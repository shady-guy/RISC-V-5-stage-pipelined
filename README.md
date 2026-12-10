# 5-Stage Pipelined RV32I RISC-V Core — RTL-to-GDSII Implementation

A 32-bit, 5-stage pipelined RISC-V (`RV32I`) processor (`FullyPipelinedCore`) featuring full data forwarding, load-use hazard detection, branch/jump resolution, and a complete Cadence ASIC RTL-to-GDSII physical design flow targeting the **Nangate 45nm Open Cell Library**.

---

## Architecture Overview

The processor implements the classic 5-stage pipeline (**IF → ID → EX → MEM → WB**) with hazard handling and forwarding across pipeline stages.

### IF — Instruction Fetch
- Program Counter (`PC`).
- `PC + 4` adder.
- `InstructionMemory`: 128-byte, byte-addressed instruction store.

### ID — Instruction Decode
- Control unit (`Control`).
- 32 × 32 register file (`Register`) with same-cycle WB-to-ID bypass.
- Immediate generator (`ImmGen`).
- Branch/jump target adder.
- Comparator (`comparator`) with EX/MEM and MEM/WB forwarding (`forwardingUnit`).
- Hazard detection (`hazardDetectionUnit`) for pipeline stalls and flushes.

### EX — Execute
- 32-bit ALU (`ALU`) supporting arithmetic, logical, shift, and comparison operations.
- 3-to-1 operand forwarding multiplexers (`Mux3to1`).
- `JALR` target calculation.

### MEM — Memory Access
- Data memory (`DataMemory`, 128-byte array).
- MEM-stage store-data forwarding from WB.

### WB — Write Back
- Writeback selection multiplexers (`Mux2to1`) choosing between:
  - ALU results.
  - Load data.
  - `PC + 4` return addresses (`JAL`/`JALR`).

---

## Top-Level Interface

**Module:** `FullyPipelinedCore`

| Port | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | System clock |
| `start` | Input | 1 | Active-low synchronous reset (`0` = reset, `1` = run) |
| `dummy_out` | Output | 1 | LSB observability tap (`pcout[0]`) |
| `pc_out` | Output | 32 | Current Program Counter (`pcout`) |
| `wb_data_out` | Output | 32 | Writeback data bus (`rdcontent`) |
| `wb_reg_write_out` | Output | 1 | Writeback register write-enable flag (`wb_regWrite`) |

---

## Repository Structure

```text
riscv5stage/
├── rtl/                        # Synthesizable Verilog RTL modules (19 files)
│   ├── top.v                   # Top-level module: FullyPipelinedCore
│   ├── PC.v                    # Program Counter register
│   ├── InstructionMemory.v     # Instruction memory
│   ├── DataMemory.v            # Data memory array
│   ├── Register.v              # 32x32 general-purpose register file
│   ├── Control.v               # Main instruction decoder and ALU/branch control
│   ├── ALU.v                   # 32-bit Arithmetic Logic Unit
│   ├── ImmGen.v                # Immediate generator (I, S, B, U, J types)
│   ├── comparator.v            # Branch comparison unit (eq, lt)
│   ├── forwardingUnit.v        # Data forwarding logic
│   ├── hazard_unit.v           # Load-use stall and control-hazard flush logic
│   ├── if_id_reg.v              # IF/ID pipeline register
│   ├── id_ex_reg.v              # ID/EX pipeline register
│   ├── ex_mem_reg.v             # EX/MEM pipeline register
│   ├── mem_wb_reg.v             # MEM/WB pipeline register
│   ├── Adder.v                  # 32-bit adder
│   ├── ShiftLeftOne.v           # Branch offset left-shifter
│   ├── Mux2to1.v                # Parameterized 2:1 multiplexer
│   └── Mux3to1.v                # Parameterized 3:1 multiplexer
│
├── tb/                         # Verification testbench and instruction test vectors
│   ├── tb_riscv.v               # Self-monitoring testbench (tb_riscv_sc)
│   └── TEST_INSTRUCTIONS*.dat  # Binary RV32I machine-code test programs
│
├── pd/                         # Physical design constraints and Cadence scripts
│   ├── riscv.sdc                # Timing constraints (50 MHz / 20.0 ns target clock)
│   ├── synth_riscv.tcl          # Cadence Genus synthesis script
│   ├── pnr_riscv.tcl            # Cadence Innovus Place & Route + GDSII export
│   └── mmmc.view                # Multi-Mode Multi-Corner (MMMC) timing setup
│
└── .gitignore                  # Ignores generated logs, waveforms, netlists, and GDS files
```

---

## EDA Toolchain & PDK

### Technology Library

**Nangate 45nm Open Cell Library**

The following technology files are used:

- `NangateOpenCellLibrary_typical.lib` — Timing and cell characterization.
- `NangateOpenCellLibrary.tech.lef` — Technology-level physical information.
- `NangateOpenCellLibrary.macro.lef` — Standard-cell physical abstracts.
- `NangateOpenCellLibrary.gds` — GDSII layout data.

### EDA Tools

| Tool | Purpose | Version |
|---|---|---|
| Cadence Xcelium (`xrun`) | RTL Simulation | — |
| Cadence Genus | Logic Synthesis | `21.14-s082_1` |
| Cadence Innovus | Place & Route / Signoff | `21.15-s110_1` |

---

## Synthesis & Physical Design Results

**Target Clock Period:** 20.000 ns (**50 MHz**)

### Stage-by-Stage PPA Summary

| Metric | Logic Synthesis (Genus) | Post-P&R (Innovus) | Delta / Notes |
|---|---:|---:|---|
| Target Clock Period | 20.000 ns (50 MHz) | 20.000 ns (50 MHz) | 2.0 ns input/output delay, 0.05 pF output load |
| Instance / Cell Count | 8,251 cells | 8,478 instances | +227 buffers/inverters from CTS and post-route optimization |
| Cell Area | 16,453.164 µm² | 16,745.498 µm² | +292.334 µm² (+1.78%) |
| Net Area (Estimated) | 13,710.027 µm² | — | Global wireload model estimate in Genus |
| Total Area (Genus Est.) | 30,163.191 µm² | — | Cell area + estimated net area |
| Core Placement Density | — | 50.87% (16,740 / 32,907) | 1.0 aspect ratio, 6.0 µm core margins |
| Worst Setup Slack (WNS) | **+16.749 ns (MET)** | **+16.434 ns (MET)** | -0.315 ns after physical placement, CTS, and routing |
| Critical Path Arrival | 3.204 ns (data path) | 3.671 ns (arrival) | Max pre-CTS frequency ~307 MHz (~3.25 ns minimum period) |
| Total Routed Wirelength | — | 165,742 µm (84,655 route segments) | 120,744 µm total net bounding-box half-perimeter |
| DRC Violations | — | **0** | Clean (`verify_drc` across all metal layers) |

### Critical Timing Path Breakdown

#### Post-Synthesis (Genus)

- **Startpoint:** `m_ex_mem_reg_rd_o_reg[1]/CK` (rising edge of `clk`).
- **Endpoint:** `m_ex_mem_reg_ALUResult_o_reg[30]/D` (falling edge).
- **Path Structure:**
  - Forwarding selection logic.
  - 32-bit ripple-carry adder/subtractor chain (`FA_X1` carry chain in `m_ALU`).
  - ALU output muxing.

**Timing:**
- Data path delay: `3.204 ns`.
- Setup time: `0.047 ns`.
- Total required time: `3.251 ns`.
- Worst Negative Slack: `+16.749 ns`.

#### Post-P&R (Innovus)

- **Startpoint:** Primary input `start`.
- **Endpoint:** `m_DataMemory_data_memory_reg[125][5]/D`.

**Timing:**
- Input delay: `2.000 ns`.
- Drive adjustment: `0.504 ns`.
- Data arrival time: `3.671 ns`.
- Required time: `20.105 ns`.
- Worst Negative Slack: `+16.434 ns`.

---

## How to Run

### 1. RTL Simulation (Cadence Xcelium)

```bash
cd tb

xrun ../rtl/*.v tb_riscv.v \
    -access +rwc \
    -timescale 1ns/1ps \
    -l ../sim/xrun_sim.log
```

### 2. Logic Synthesis (Cadence Genus)

```bash
cd pd

genus -no_gui -f synth_riscv.tcl
```

**Generated outputs:**

- `riscv_netlist.v`
- `riscv_mapped.sdc`
- `report_area.txt`
- `report_timing.txt`
- `report_power.txt`

### 3. Place & Route and GDSII Generation (Cadence Innovus)

```bash
cd pd

innovus -no_gui -files pnr_riscv.tcl
```

The physical design flow performs:

1. Floorplanning.
2. `VDD`/`VSS` power ring and rail routing.
3. Placement optimization.
4. Clock Tree Synthesis (CCOpt).
5. Signal routing.
6. Post-route OCV optimization.
7. Filler cell insertion.
8. DRC and connectivity verification.
9. GDSII export.

**Generated outputs:**

- `riscv_post_pnr.v`
- `pnr_area.txt`
- `pnr_timing.txt`
- `riscv.gds` (approximately 14 MB)

---

## Implementation Summary

The project implements a complete RTL-to-GDSII flow for a 32-bit, 5-stage pipelined RV32I processor using Cadence EDA tools and the Nangate 45nm Open Cell Library.

The implementation achieves:

- **50 MHz target clock frequency.**
- **Positive setup slack** at both synthesis and post-route stages.
- **16,745.498 µm² post-route standard-cell area.**
- **50.87% core placement density.**
- **Zero reported DRC violations.**
- **Complete GDSII layout generation.**
