# Verilog Projects

Two RTL designs written in SystemVerilog. The 8-bit ALU computes a result from the current inputs. The traffic light controller uses a counter and a state register to sequence three phases over 15 clock cycles.

## [8-bit arithmetic logic unit](alu-design.sv)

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

## [Traffic light controller](traffic-light-controller-fsm.sv)

**Top module** `traffic_light_top`

A 3-bit counter runs from 0 through 4. When the count reaches 4, `advance` goes high for one clock period. On the next rising edge, the counter returns to 0 and the controller updates its two state bits using Boolean next-state equations.

| Rising edges since reset release | Phase output `q[1:0]` |
| --- | :---: |
| 0–4 | `00` |
| 5–9 | `01` |
| 10–14 | `10` |
| 15 | `00` (sequence repeats) |

The active-high synchronous reset clears both registers on a rising edge. The unused state `11` returns to `00` on the next rising edge regardless of `advance`. The top module exposes the phase code directly, leaving the mapping to individual lamps to the surrounding circuit.

## Compile with Icarus Verilog

Run these commands from the repository root to check each design without generating an executable.

```sh
iverilog -g2012 -t null -s ALU_top_module alu-design.sv
iverilog -g2012 -t null -s traffic_light_top traffic-light-controller-fsm.sv
```

These commands check syntax and module connections. Functional simulation requires a testbench.
