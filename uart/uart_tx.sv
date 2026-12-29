/*
    Design Specification
    ----------------------------
    Clock Frequency: 100 MHz
    Baud Rate: 115,200 bits/sec
    Data format: 8N1
    Bit order: LSB first
    Reset: Synchronous, active high
    Idle output: HIGH
    Clock cycles per bit: 868
    Clock cycles per frame: 8,680

    Behavioral Requirements
    ----------------------------
    Accept a transmission request when idle
    Capture the input byte into an internal register
    Ignore transmission requests while busy
    Transmit each bit for exactly 868 clock cycles
    Assert tx_busy throughout the frame
    Pulse tx_done for one clock cycle upon completion
    Return to idle after the stop bit
*/

module uart_tx #(
    // Constants that can be overridden during module instantiation
    parameter integer CLK_FREQ = 100_000_000,
    parameter integer BAUD_RATE = 115_200
)(
    // Input and output ports
    input clk,
    input reset,
    input tx_start,
    input [7:0] tx_data,
    output logic tx_serial,
    output logic tx_busy,
    output logic tx_done
);
    localparam integer CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam integer COUNTER_WIDTH = $clog2(CLKS_PER_BIT);

    typedef enum logic [1:0] {
        IDLE,
        START,
        DATA,
        STOP
    } state_t;

    state_t state;

    logic [COUNTER_WIDTH-1:0] baud_counter;
    logic [2:0] bit_index;
    logic [7:0] shift_reg;

    logic bit_tick;
    logic last_bit;
    
    assign bit_tick = (baud_counter == CLKS_PER_BIT - 1);
    assign last_bit = (bit_index == 3'd7);

    always_ff @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            shift_reg <= '0;
            baud_counter <= '0;
            bit_index <= '0;
            tx_serial <= 1'b1;
            tx_busy <= 1'b0;
            tx_done <= 1'b0;
        end
        else begin
            tx_done <= 1'b0;

            case (state)
                IDLE: begin
                    tx_serial <= 1'b1;
                    tx_busy <= 1'b0;
                    baud_counter <= '0;
                    bit_index <= '0;

                    if (tx_start) begin
                        state <= START;
                        tx_serial <= 1'b0; // TX serial brought low to indicate beginning of the UART communication
                        tx_busy <= 1'b1;
                        shift_reg <= tx_data;
                    end
                end

                START: begin
                    if (bit_tick) begin
                        state <= DATA;
                        tx_serial <= shift_reg[0];
                        shift_reg <= shift_reg >> 1;
                        baud_counter <= '0;
                    end else begin
                        baud_counter <= baud_counter + 1;
                    end
                end

                DATA: begin
                    if (last_bit && bit_tick) begin
                        state <= STOP;
                        tx_serial <= 1'b1;
                        baud_counter <= '0;

                    end else if (bit_tick) begin
                        baud_counter <= '0;
                        tx_serial <= shift_reg[0];
                        shift_reg <= shift_reg >> 1;
                        bit_index <= bit_index + 1;

                    end else begin
                        baud_counter <= baud_counter + 1;
                    end
                end

                STOP: begin
                    if (bit_tick) begin
                        state <= IDLE;
                        tx_done <= 1'b1;
                        tx_busy <= 1'b0;
                        baud_counter <= '0;
                    end else begin
                        baud_counter <= baud_counter + 1;
                    end
                end

                default: begin
                    state <= IDLE;
                    tx_serial <= 1'b1;
                    tx_busy <= 1'b0;
                    baud_counter <= '0;
                    bit_index <= '0;
                end
            endcase
        end
    end
endmodule
