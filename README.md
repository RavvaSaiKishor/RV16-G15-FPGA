# RV16-G15-FPGA
B.Tech Digital VLSI Circuits – Group G15, Task 15: System Bus and Data RAM
# G15 — Task 15: System Bus and Data RAM

**Project:** RV16 Processor  
**Group:** G15  
**Task:** T15 — System Bus and Data RAM  
**Target FPGA:** AMD/Xilinx ZCU104 (`xczu7ev-ffvc1156-2-e`)  
**Synthesis tool:** Vivado 2026.1

---

## 1. Project Contents

### RTL
- `rtl/bus.v` — Combinational system-bus address decoder and slave return-path multiplexer.
- `rtl/dmem.v` — 16,384 × 16-bit data memory with byte-enable writes and synchronous reads.
- `rtl/bus_checker.v` — Simulation-only bus protocol checker.

### Testbenches
- `tb/tb_bus.v` — Self-checking system-bus testbench.
- `tb/tb_dmem.v` — Self-checking data-memory testbench.
- `tb/tb_bus_reference.v` — Additional testbench for the four-cycle bus sequence shown in the Task 15 timing reference.

### Shared definitions and initialization
- `include/rv16_defs.vh` — Shared project definitions supplied by the coordinator.
- `dmem.hex` — Data-memory initialization file containing 16,384 hexadecimal halfwords.

### Build
- `Makefile` — Builds and runs the bus and data-memory testbenches using Icarus Verilog.

### Documentation and reports
- `doc/bus_utilization_synth.rpt` — Bus synthesis utilization report.
- `doc/dmem_utilization_synth.rpt` — Data-memory synthesis utilization report.
- `doc/dmem_timing_summary.rpt` — Data-memory timing summary with the 50 MHz clock constraint.
- `doc/bus_timing_paths.rpt` — Bus post-synthesis input-to-output timing-path report.
- `doc/tb_bus.vcd` — Bus simulation waveform.
- `doc/tb_dmem.vcd` — Data-memory simulation waveform.
- `doc/tb_bus_waveform.png` — Bus verification waveform screenshot.
- `doc/tb_dmem_waveform.png` — Data-memory verification waveform screenshot.
- `doc/tb_bus_reference_waveform.png` — Additional waveform showing the four-cycle reference sequence.

---

## 2. Module Interfaces

### 2.1 System Bus (`bus`)

| Port | Direction | Width | Description |
|---|---|---:|---|
| `m_req` | Input | 1 | Master request |
| `m_we` | Input | 1 | Master write enable |
| `m_addr` | Input | 16 | Master address |
| `m_wdata` | Input | 16 | Master write data |
| `m_be` | Input | 2 | Master byte enables |
| `m_rdata` | Output | 16 | Read data returned to master |
| `m_ready` | Output | 1 | Master transaction ready |
| `m_err` | Output | 1 | Unmapped-address error |
| `s_req` | Output | 6 | Request to each slave |
| `s_we` | Output | 1 | Broadcast write enable |
| `s_addr` | Output | 16 | Broadcast address |
| `s_wdata` | Output | 16 | Broadcast write data |
| `s_be` | Output | 2 | Broadcast byte enables |
| `s0_rdata`–`s5_rdata` | Input | 16 each | Read data from six slaves |
| `s_ready` | Input | 6 | Ready signals from six slaves |

### 2.2 Data Memory (`dmem`)

| Port | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | System clock |
| `rst` | Input | 1 | Active-high synchronous reset |
| `req` | Input | 1 | Memory request |
| `we` | Input | 1 | Write enable |
| `addr` | Input | 16 | Memory byte address |
| `wdata` | Input | 16 | Write data |
| `be` | Input | 2 | Byte enables |
| `rdata` | Output | 16 | Read data |
| `ready` | Output | 1 | Transaction ready |

The implemented module interfaces follow the Task 15 port definitions.

---

## 3. Design Description

### 3.1 System Bus (`rtl/bus.v`)

The system bus is a combinational address decoder and return-path multiplexer connecting one master to six slaves.

**Address decoding**

| Address range | Selected slave |
|---|---|
| `0000–7FFF` | Slave 0 — RAM |
| `8000–80FF` | Slave 1 — GPIO |
| `8100–81FF` | Slave 2 — UART |
| `8200–82FF` | Slave 3 — Timer |
| `8300–83FF` | Slave 4 — INTC |
| `8400–84FF` | Slave 5 — MMU |
| `8500–FFFF` | Unmapped |

**Operation**
- The decoder generates a one-hot slave selection.
- `s_req[i]` is the master request qualified by the selection of slave `i`.
- Write enable, address, write data, and byte enables are broadcast to the slave interface.
- Read data and ready are returned from the selected slave.
- For an unmapped address, when `m_req` is asserted, the bus asserts `m_ready` and `m_err`, returns zero on `m_rdata`, and does not assert any slave request.
- The bus adds no clock-cycle latency.

### 3.2 Data Memory (`rtl/dmem.v`)

The data memory implements 16,384 words of 16 bits each, for a total capacity of 32 KiB.

**Memory implementation**
- Block RAM inference is requested using the `ram_style = "block"` attribute.
- Address bits `[14:1]` select the 16-bit memory word.
- The memory is initialized using `$readmemh` and the `INIT_FILE` parameter.
- Each initialization-file line contains one four-digit hexadecimal halfword.

**Write operation**
- Writes have zero wait states.
- `ready = req && we`.
- `be[0]` enables the lower byte.
- `be[1]` enables the upper byte.
- Memory writes occur on the rising clock edge.

**Read operation**
- Reads use one wait state.
- The first read cycle captures the requested memory data.
- The following cycle asserts `ready` and provides the read data.
- The `rd_pend` flag tracks a pending read.
- Back-to-back reads are supported, with each read taking two cycles.

**Reset**
- Reset is active-high and synchronous.
- Reset clears the pending-read state and output data; it does not clear the RAM contents.

---

## 4. Verification

### 4.1 Simulation method

The bus and data-memory testbenches were compiled and run with Icarus Verilog. The project `make test` target successfully compiled and executed both testbenches.

Run from the project root:

```sh
make test
```

### 4.2 Required test coverage

| Test ID | Verification item | Result |
|---|---|---|
| T15-1 | Address decoder and slave selection | PASS |
| T15-2 | Return path and wait-state tests | PASS |
| T15-3 | Unmapped-address handling | PASS |
| T15-4 | Halfword and byte writes with byte enables | PASS |
| T15-5 | Consecutive reads, read-after-write, and write-after-read | PASS |
| T15-6 | Memory initialization using `INIT_FILE` | PASS |
| T15-7 | Bus protocol checker on master and RAM interfaces | PASS |

### 4.3 Testbench files
- `tb/tb_bus.v` — System-bus verification, including T15-1, T15-2, T15-3, and bus-checker tests.
- `tb/tb_dmem.v` — Data-memory verification, including T15-4, T15-5, T15-6, and RAM-checker tests.
- `tb/tb_bus_reference.v` — Additional focused test of the four-cycle reference sequence.
- `rtl/bus_checker.v` — Simulation-only protocol checker instantiated by the testbenches.

### 4.4 Simulation results
- Bus testbench: PASS.
- Data-memory testbench: PASS.
- Master-side and RAM-side protocol checker error counts: 0 in the tested cases.
- Memory initialization test: PASS.
- Combined `make test` execution: PASS.
- The additional reference-sequence testbench reports PASS for all four checked transactions.

### 4.5 Waveform evidence
- `doc/tb_bus_waveform.png` — System-bus verification waveform.
- `doc/tb_dmem_waveform.png` — Data-memory verification waveform.
- `doc/tb_bus_reference_waveform.png` — Focused waveform for the four-cycle sequence in the Task 15 reference timing diagram.
- `doc/tb_bus.vcd` and `doc/tb_dmem.vcd` — VCD files generated by the main testbenches.

The additional reference sequence is:
1. Cycle 1: GPIO write to slave 1, with zero wait states.
2. Cycles 2–3: RAM read from slave 0, with one wait state.
3. Cycle 4: Unmapped-address transaction.

The screenshots are waveform evidence; the self-checking testbench PASS results are the functional verification results.

---

## 5. FPGA Synthesis and Timing

### 5.1 Target device and tool
- FPGA board: AMD/Xilinx ZCU104.
- FPGA device: `xczu7ev-ffvc1156-2-e`.
- Tool: Vivado 2026.1.
- Bus and data-memory synthesis: Successful.

### 5.2 Data-memory utilization

| Resource | Used |
|---|---:|
| CLB LUTs | 14 |
| CLB Registers | 1 |
| LUT as Memory | 0 |
| RAMB36E2 | 8 |
| RAMB18 | 0 |
| URAM | 0 |
| DSPs | 0 |

### 5.3 System-bus utilization

| Resource | Used |
|---|---:|
| CLB LUTs | 58 |
| CLB Registers | 0 |
| LUT as Memory | 0 |
| Block RAM | 0 |
| DSPs | 0 |

### 5.4 Synthesis observations
- The data memory was inferred using eight RAMB36E2 block RAM primitives.
- No LUT-based memory was inferred.
- The bus decoder and return-path multiplexer were synthesized as combinational logic.
- Both modules completed Vivado synthesis successfully.
- Utilization figures are out-of-context synthesis results for the selected ZCU104 FPGA device.

### 5.5 Synthesis reports
- `doc/bus_utilization_synth.rpt`
- `doc/dmem_utilization_synth.rpt`

### 5.6 Data-memory timing summary

The data-memory timing analysis was performed with a 50 MHz clock constraint (20.000 ns period).

| Timing parameter | Reported value |
|---|---:|
| Clock period | 20.000 ns |
| Clock frequency | 50 MHz |
| Worst Negative Slack (WNS) | +18.663 ns |
| Total Negative Slack (TNS) | 0.000 ns |
| Worst Hold Slack (WHS) | +0.090 ns |
| Total Hold Slack (THS) | 0.000 ns |
| Setup failing endpoints | 0 |
| Hold failing endpoints | 0 |

**Timing interpretation:** The reported summary has positive worst setup and hold slack and zero failing endpoints for the applied constraints. WNS and WHS are slack values; they are not themselves the actual worst-path propagation delay.

**Report:** `doc/dmem_timing_summary.rpt`

### 5.7 System-bus input-to-output timing path

The bus has no clock input and is combinational. Its timing was therefore examined using a post-synthesis input-to-output timing-path report rather than a clock-period slack result.

The Vivado report identifies the following maximum path:

| Parameter | Reported value |
|---|---:|
| Startpoint | `m_addr[14]` (input port) |
| Endpoint | `m_rdata[0]` (output port) |
| Data path delay | 3.232 ns |
| Logic delay | 1.780 ns |
| Routing delay | 1.452 ns |
| Logic levels | 6 |

The reported path traverses the address-selection and read-data return logic. The 3.232 ns figure includes the FPGA input and output buffer delays shown in the report. It is a post-synthesis input-to-output path estimate; it is not a routed, placement-and-routing timing result. The report shows infinite slack because no clock or input/output delay constraints were applied to this combinational out-of-context bus.

**Report:** `doc/bus_timing_paths.rpt`

---

## 6. Task-Specific Requirements and Integration

### 6.1 Functional and implementation requirements
- The system bus decodes the RAM and memory-mapped peripheral address regions.
- Unmapped addresses return ready and error responses with zero read data.
- Data RAM capacity is 16,384 × 16 bits (32 KiB).
- Synthesis inferred eight RAMB36E2 blocks for the data memory.
- No LUT-based memory was inferred.
- Data RAM supports byte-enable writes and synchronous reads.
- Writes use zero wait states; reads use one wait state.

### 6.2 Timing evidence
- Data-memory clock constraint: 50 MHz (20.000 ns period).
- Data-memory timing summary: WNS +18.663 ns, WHS +0.090 ns, and zero setup/hold failing endpoints for the reported constraints.
- System-bus post-synthesis input-to-output path report: 3.232 ns, including input and output buffer delays.
- The bus report is unconstrained for clock slack; its infinite slack must not be interpreted as a timing pass against a clock period.

### 6.3 Integration dependencies and scope
- `include/rv16_defs.vh` is the shared project header supplied by the coordinator.
- The bus master interface is intended to connect to upstream processor/cache logic.
- The slave interfaces are intended to connect to the assigned memory-mapped peripherals.
- Full-system integration and physical ZCU104 board-level testing have not been performed as part of this standalone task verification.

---

## 7. Remaining Scope and Limitations

- The bus timing report is a post-synthesis input-to-output estimate. A routed timing result would require the relevant implementation flow and appropriate I/O constraints.
- The data-memory timing summary reports slack against the applied 50 MHz clock constraint; the slack values should not be presented as propagation delay.
- Full-system integration has not yet been verified.
- Physical ZCU104 board-level testing has not yet been completed.

---

## 8. Reproducing the Simulation

From the extracted project root, with Icarus Verilog and GNU Make installed and available on `PATH`, run:

```sh
make test
```

To run the additional four-cycle reference test separately:

```sh
iverilog -g2005 -Wall -Iinclude -s tb_bus_reference -o build/tb_bus_reference.vvp rtl/bus.v tb/tb_bus_reference.v
vvp build/tb_bus_reference.vvp
```

The data-memory testbench uses the relative initialization-file name `dmem.hex`; keep that file in the project root when running the tests.
