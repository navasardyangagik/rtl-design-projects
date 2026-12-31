# RTL Design Projects

Three SystemVerilog designs with self-checking testbenches. All four simulations pass with Icarus Verilog.

| Design | RTL | Verification |
| --- | --- | --- |
| UART transmitter | [uart_tx.sv](uart/uart_tx.sv) | [265 tests](uart/uart_tx_tb.sv) covering every byte, reset recovery and requests while busy |
| 8-bit ALU | [alu-design.sv](alu/alu-design.sv) | [17 directed cases](alu/alu_self_verification_testbench.sv) and [524,288 input combinations](alu/alu_self_verification_testbench_FULL_TEST.sv) |
| Traffic light FSM | [Controller and timer](traffic-light/traffic-light-controller-fsm.sv) | [44 clock-edge checks](traffic-light/traffic_light_testbench.sv) for reset and three five-cycle phases |

## UART transmitter

`uart_tx` sends 8N1 frames with one start bit, eight data bits LSB first, no parity and one stop bit. At the default 100 MHz clock and 115,200 baud setting, each bit lasts 868 clock cycles and each frame lasts 86.8 µs.

Pulse `tx_start` for one clock cycle while idle to capture `tx_data[7:0]`. The transmitter holds `tx_busy` high throughout the frame, ignores new requests while busy and pulses `tx_done` for one cycle after the stop bit. A synchronous active-high reset aborts the frame and returns `tx_serial` high.

The testbench checks `tx_serial`, `tx_busy` and `tx_done` on every clock cycle for all 256 byte values. It also interrupts each of the START, DATA and STOP phases with a reset, verifies a fresh transmission after each reset, and injects a second request during each phase to check that the original frame finishes on time.

## 8-bit ALU

`ALU_top_module` computes five operations in parallel and selects the low eight bits of the result using `opcode[2:0]`. Opcodes `000` through `100` select ADD, SUB, AND, OR and XOR respectively. The three reserved opcodes return zero.

The exhaustive testbench compares the result and all four flags against an independent reference model for every pair of 8-bit operands and all eight opcodes. The flags are carry or borrow, zero, negative and signed overflow (CZNV).

| Addition | Result | CZNV | Explanation |
| --- | --- | --- | --- |
| `0xFF + 0x01` | `0x00` | `1100` | Unsigned carry, zero result |
| `0x7F + 0x01` | `0x80` | `0011` | Signed overflow, sign bit set |

## Run the simulations

Run any command pair from the repository root with Icarus Verilog installed.

```sh
# UART transmitter
iverilog -g2012 -u -s uart_tx_tb -o uart_tx.vvp uart/uart_tx.sv uart/uart_tx_tb.sv
vvp uart_tx.vvp

# ALU — exhaustive
iverilog -g2012 -u -s tb -o alu_exhaustive.vvp alu/alu-design.sv alu/alu_self_verification_testbench_FULL_TEST.sv
vvp alu_exhaustive.vvp

# ALU — directed
iverilog -g2012 -u -s tb -o alu_directed.vvp alu/alu-design.sv alu/alu_self_verification_testbench.sv
vvp alu_directed.vvp

# Traffic light controller
iverilog -g2012 -u -s tb -o traffic_light.vvp traffic-light/traffic-light-controller-fsm.sv traffic-light/traffic_light_testbench.sv
vvp traffic_light.vvp
```

The directed ALU and traffic light simulations each write `dump.vcd`. Run `gtkwave dump.vcd` to inspect the latest waveform.
