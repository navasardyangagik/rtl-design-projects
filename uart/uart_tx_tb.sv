`timescale 1ns/1ps

module uart_tx_tb;

    localparam int CLOCK_FREQUENCY = 100_000_000;
    localparam int BAUD_RATE = 115_200;
    localparam int CLOCK_PERIOD = 1_000_000_000/CLOCK_FREQUENCY;
    localparam int CLOCKS_PER_BIT = CLOCK_FREQUENCY / BAUD_RATE;
    localparam int BIT_DURATION = CLOCK_PERIOD * CLOCKS_PER_BIT; // in nanoseconds
    localparam int FRAME_DURATION = 10 * BIT_DURATION; // in nanoseconds

    logic reset;
    logic tx_start;

    logic clk = 1'b0;

    logic [7:0] tx_data;
    logic tx_serial;
    logic tx_busy;
    logic tx_done;

    uart_tx #(
        .CLK_FREQ(CLOCK_FREQUENCY),
        .BAUD_RATE(BAUD_RATE)
    ) DUT (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    always #(CLOCK_PERIOD / 2) clk = ~clk; // generate the 100 MHz Clock

    initial begin
        #(2 * FRAME_DURATION);
        $fatal(1, "Simulation timed out");
    end

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, uart_tx_tb);

        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = '0;
        
        repeat (5) @(negedge clk);
        
        reset = 1'b0;


        repeat (5) @(negedge clk);

        tx_data = 8'h53;

        @(negedge clk);
        tx_start = 1'b1;

        @(negedge clk);
        tx_start = 1'b0;
        
        wait (tx_done);
        repeat (5) @(negedge clk);

        $finish;
    end
endmodule
