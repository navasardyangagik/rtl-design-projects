# RTL Design Projects

Two RTL designs written in SystemVerilog. The 8-bit ALU computes a result from the current inputs. The traffic light controller uses a counter and a state register to sequence three phases over 15 clock cycles.

| Project | RTL | Testbench |
| --- | --- | --- |
| 8-bit ALU | [alu-design.sv](alu/alu-design.sv) | Pending |
| Traffic light FSM | [traffic-light-controller-fsm.sv](traffic-light/traffic-light-controller-fsm.sv) | [traffic_light_testbench.sv](traffic-light/traffic_light_testbench.sv) |

## 8-bit arithmetic logic unit

**Top module** `ALU_top_module`

Five combinational modules operate on the same unsigned operands, `A[7:0]` and `B[7:0]`, in parallel. A multiplexer selects the 8-bit result using `opcode[2:0]`. A separate selector drives the shared `carry` flag.

| Opcode | Operation | `result[7:0]` | `carry` |
| :---: | --- | --- | --- |
| `000` | Add | `A + B` | 1 if the sum exceeds 255 |
| `001` | Subtract | `A - B` | 1 if `A < B` (borrow) |
| `010` | Bitwise AND | `A & B` | 0 |
| `011` | Bitwise OR | `A \| B` | 0 |
| `100` | Bitwise XOR | `A ^ B` | 0 |
| `101`, `110`, `111` | Unused | `0` | 0 |

The adder and subtractor keep a ninth bit for carry or borrow. For example, adding `8'hFF` and `8'h01` produces `8'h00` with carry set. Subtracting `8'h01` from `8'h00` produces `8'hFF` with borrow set.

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

## Compile the ALU

The ALU currently has no testbench. This command checks syntax and module connections only.

```sh
iverilog -g2012 -t null -s ALU_top_module alu/alu-design.sv
```
