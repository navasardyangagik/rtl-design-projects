# SystemVerilog RTL Projects

The UART transmitter passed **265 self-checking tests** in Vivado XSim and met its **100 MHz** clock constraint after place and route on an Artix-7 XC7A100T.

| Design | RTL | Verification |
| --- | --- | --- |
| UART transmitter | [8N1 transmitter](uart/uart_tx.sv) | [256 byte values and 9 directed tests](uart/uart_tx_tb.sv) |
| 8-bit ALU | [Combinational datapath](alu/alu-design.sv) | [17 directed tests](alu/alu_self_verification_testbench.sv) and [524,288 input combinations](alu/alu_self_verification_testbench_FULL_TEST.sv) |
| Traffic light FSM | [Controller and timer](traffic-light/traffic-light-controller-fsm.sv) | [44 clock-edge checks](traffic-light/traffic_light_testbench.sv) covering reset, three five-cycle phases and restart |

## UART transmitter

A one-cycle pulse on `tx_start` while idle loads `tx_data[7:0]` into a shift register. The transmitter sends a low start bit, eight data bits LSB first and a high stop bit, with no parity. At the default 100 MHz clock and 115,200 baud setting, each bit lasts 868 clocks and a frame takes 86.8 µs.

The testbench samples `tx_serial`, `tx_busy` and `tx_done` on falling clock edges. All 265 tests passed with zero mismatches.

| Scenario | Tests | Expected behavior |
| --- | ---: | --- |
| Every byte from `0x00` to `0xFF` | 256 | Each bit lasts 868 clocks. `tx_busy` stays high through the stop bit and `tx_done` pulses for one clock. |
| Synchronous reset during start, data or stop | 3 | The frame aborts, the serial line returns high and both status outputs clear. |
| First transmission after each reset | 3 | A new frame completes normally. |
| Second request during start, data or stop | 3 | The transmitter ignores the request and finishes the original byte on schedule. |

### FPGA implementation

Vivado 2026.2 targeted `xc7a100tcsg324-1` with `uart_tx` as the top module. The only timing constraint was a 10 ns system clock.

```tcl
create_clock -name sys_clk -period 10.000 [get_ports clk]
```

| Resource | After synthesis | After placement |
| --- | ---: | ---: |
| LUTs | 29 | 28 |
| Flip-flops | 26 | 26 |
| Block RAM tiles | 0 | 0 |
| DSP slices | 0 | 0 |

After routing, all 36 constrained endpoints passed setup and hold checks. Worst setup slack was **+5.907 ns** and worst hold slack was **+0.168 ns**.

The tightest setup path ran from baud counter bit 7 through three LUTs to the clock enable of shift register bit 0. Routing accounted for 2.764 ns of the 3.620 ns data path delay.

These results cover internal timing. Board pin assignments, external I/O timing and hardware testing remain open.

## 8-bit ALU

The ALU computes ADD, SUB, AND, OR and XOR in parallel. Opcodes `000` through `100` select those operations in order. The three reserved opcodes return zero.

The exhaustive testbench checks the 8-bit result and four flags against a reference model for all 256 × 256 operand pairs and eight opcodes. The flags are carry or borrow, zero, negative and signed overflow (CZNV).

| Addition | Result | CZNV | Explanation |
| --- | --- | --- | --- |
| `0xFF + 0x01` | `0x00` | `1100` | Unsigned carry and zero result |
| `0x7F + 0x01` | `0x80` | `0011` | Signed overflow and sign bit set |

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
