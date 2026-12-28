
# RTL Design Projects

Two SystemVerilog designs with self-checking testbenches. The 8-bit ALU passed **524,288 of 524,288 binary input combinations** in RTL simulation. The traffic light controller sequences three phases over 15 clock cycles.

| Project | RTL | Verification |
| --- | --- | --- |
| 8-bit ALU | [ALU datapath](alu/alu-design.sv) | [17 directed cases](alu/alu_self_verification_testbench.sv) · [Exhaustive test](alu/alu_self_verification_testbench_FULL_TEST.sv) |
| Traffic light FSM | [Controller and timer](traffic-light/traffic-light-controller-fsm.sv) | [44 clock-edge checks](traffic-light/traffic_light_testbench.sv) |

## 8-bit arithmetic logic unit

**Top module** `ALU_top_module`

Five combinational modules operate on `A[7:0]` and `B[7:0]` in parallel. A multiplexer selects the 8-bit result using `opcode[2:0]`. The ALU requires no clock or reset.

| Opcode | Operation | Result (low 8 bits) | Carry or borrow |
| :---: | --- | --- | --- |
| `000` | Add | `A + B` | 1 if the unsigned sum exceeds 255 |
| `001` | Subtract | `A - B` | 1 if unsigned `A < B` |
| `010` | Bitwise AND | `A & B` | 0 |
| `011` | Bitwise OR | `A \| B` | 0 |
| `100` | Bitwise XOR | `A ^ B` | 0 |
| `101`, `110`, `111` | Reserved | `0` | 0 |

### Status flags

Both testbenches report flags in **CZNV** order.

| Flag | Output | Set when |
| :---: | --- | --- |
| C | `carry` | The ninth bit of the extended sum or difference indicates unsigned carry or borrow. |
| Z | `zero` | All eight result bits are zero. |
| N | `negative` | Bit 7 of the result is 1. |
| V | `overflow` | The signed sum or difference falls outside −128 through +127. |

For example, `0xFF + 0x01` produces `0x00` with `CZNV = 1100`. The unsigned sum is 256, while the signed sum is −1 + 1 = 0. In contrast, `0x7F + 0x01` produces `0x80` with `CZNV = 0011` because +128 exceeds the signed range. Reserved opcodes return zero with `CZNV = 0100`.

### Verification results

| Simulation | Coverage | Passed | Failed |
| --- | --- | ---: | ---: |
| Directed | Arithmetic boundaries, bitwise operations and reserved opcodes | 17 | 0 |
| Exhaustive | 256 values of A × 256 values of B × 8 opcodes | 524,288 | 0 |

The exhaustive testbench checks the result and all four flags against a reference model for each input combination. The model uses 32-bit integers to check carry, borrow and signed overflow before truncation. It derives zero and negative from the expected 8-bit result. A case-inequality comparison (`!==`) also catches unknown or high-impedance output bits.

The exhaustive run reports cumulative errors after each opcode and requires exactly 524,288 checks with zero mismatches to pass.

### Run the ALU simulations

Run these commands from the repository root with Icarus Verilog. Compile each testbench separately because both define a module named `tb`.

**Exhaustive verification**

```sh
iverilog -g2012 -s tb -o alu_exhaustive.vvp alu/alu-design.sv alu/alu_self_verification_testbench_FULL_TEST.sv
vvp alu_exhaustive.vvp
```

**Directed verification with waveforms**

```sh
iverilog -g2012 -s tb -o alu_directed.vvp alu/alu-design.sv alu/alu_self_verification_testbench.sv
vvp alu_directed.vvp
gtkwave dump.vcd
```

GTKWave is optional. To investigate an exhaustive failure, reproduce the reported operands and opcode in the directed testbench. Inspect `result` and the four flags alongside the internal arithmetic results. The exhaustive testbench skips waveform generation.

## Traffic light controller

**Top module** `traffic_light_top`

A 3-bit counter runs from 0 through 4. When the count reaches 4, `advance` goes high for one clock period. On the next rising edge, the counter returns to 0 and the controller updates its two state bits using Boolean next-state equations.

| Rising edges since reset release | Phase output `q[1:0]` |
| --- | :---: |
| 0–4 | `00` |
| 5–9 | `01` |
| 10–14 | `10` |
| 15 | `00` (sequence repeats) |

The active-high synchronous reset clears both registers on a rising edge. The unused state `11` returns to `00` on the next rising edge regardless of `advance`. The top module exposes the phase code directly, leaving the mapping to individual lamps to the surrounding circuit.

## Run the traffic light simulation

From the repository root, use Icarus Verilog to compile the controller and its self-checking testbench together.

```sh
iverilog -g2012 -s tb -o traffic_light.vvp traffic-light/traffic-light-controller-fsm.sv traffic-light/traffic_light_testbench.sv
vvp traffic_light.vvp
```

The testbench generates a 10 ns clock and checks the state, counter, and advance signal after each rising edge. It asserts reset while advance is high to verify reset priority, then checks that the sequence restarts. A mismatch stops the simulation.

Expected output on success

```text
PASS: 44 clock-edge checks; reset, five-cycle timing, state sequence and restart.
```

Open the generated waveform with `gtkwave dump.vcd` to inspect `clk`, `reset`, `dut.timer.count`, `dut.advance_wire`, and `q`.
