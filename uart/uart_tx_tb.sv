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

    integer tests = 0;
    integer errors = 0;

    task automatic check_uart_tx(
        input logic [7:0] test_data
    );
        begin
            tests = tests + 1;
            // Verify the idle conditions
            if ({tx_serial, tx_busy, tx_done} !== 3'b100) begin
                errors = errors + 1;
                $display("FAIL Incorrect idle conditions at time %0t", $time);
                $display("Expected: serial=1 busy=0 done=0");
                $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
            end

            // Initiate transmission
            tx_data = test_data;

            @(negedge clk);
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Verify start bit
            repeat (CLOCKS_PER_BIT) begin
                if ({tx_serial, tx_busy, tx_done} !== 3'b010) begin
                    errors = errors + 1;
                    $display("FAIL Incorrect start bit at time %0t", $time);
                    $display("Expected: serial=0 busy=1 done=0");
                    $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                end

                @(negedge clk);
            end

            // Verify data bits
            for (int i = 0; i < 8; i++) begin
                repeat (CLOCKS_PER_BIT) begin
                    if ({tx_serial, tx_busy, tx_done} !== {test_data[i], 1'b1, 1'b0}) begin
                        errors = errors + 1;
                        $display("FAIL Incorrect data bit D%0d transmitted at time %0t", i, $time);
                        $display("Expected: serial=%b busy=1 done=0", test_data[i]);
                        $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                    end

                    @(negedge clk);
                end
            end

            // Verify stop bit
            repeat (CLOCKS_PER_BIT) begin
                if ({tx_serial, tx_busy, tx_done} !== 3'b110) begin
                    errors = errors + 1;
                    $display("FAIL Incorrect stop bit at time %0t", $time);
                    $display("Expected: serial=1 busy=1 done=0");
                    $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                end

                @(negedge clk);
            end

            // Verify completion: TX_DONE should be high for one clock cycle
            if ({tx_serial, tx_busy, tx_done} !== 3'b101) begin
                errors = errors + 1;
                $display("FAIL: Incorrect completion at time %0t", $time);
            end

            @(negedge clk);

            // Verify we have reached the normal idle conditions
            if ({tx_serial, tx_busy, tx_done} !== 3'b100) begin
                errors = errors + 1;
                $display("FAIL: Failed to return to idle at time %0t", $time);
            end
        end
    endtask

    task automatic check_reset(
        input logic [7:0] test_data,
        input int cycles_before_reset
    );
        begin
            tests = tests + 1;

            // Initiate transmission
            tx_data = test_data;

            @(negedge clk);
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            repeat (cycles_before_reset) @(negedge clk);

            if ({tx_busy, tx_done} !== 2'b10) begin
                errors = errors + 1;
                $display("FAIL: Transmitter not busy before reset at time %0t", $time);
            end

            reset = 1'b1;

            @(negedge clk);
            if ({tx_serial, tx_busy, tx_done} !== 3'b100) begin
                errors = errors + 1;
                $display("FAIL: Reset didn't properly work for cycle count %0d", cycles_before_reset);
                $display("Expected: serial=1 busy=0 done=0");
                $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
            end

            reset = 1'b0;

            @(negedge clk);

            // Verify idle behavior is back
            if ({tx_serial, tx_busy, tx_done} !== 3'b100) begin
                errors = errors + 1;
                $display("FAIL: Failed to return to idle at time %0t", $time);
            end
        end
    endtask

    task automatic check_busy_request(
        input logic [7:0] original_data,
        input logic [7:0] new_data,
        input int cycles_before_request
    );
        int cycles_elapsed_count = 0;
        int injection_count = 0; // To later verify in the end if we only got one injectin like we should have.

        begin
            tests = tests + 1;
            tx_data = original_data;

            @(negedge clk);
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Verify start bit
            repeat (CLOCKS_PER_BIT) begin
                tx_start = (cycles_elapsed_count == cycles_before_request);

                if (tx_start) begin
                    tx_data = new_data;
                    injection_count = injection_count + 1;
                end

                if ({tx_serial, tx_busy, tx_done} !== 3'b010) begin
                    errors = errors + 1;
                    $display("FAIL Incorrect start bit at time %0t", $time);
                    $display("Expected: serial=0 busy=1 done=0");
                    $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                end
                cycles_elapsed_count = cycles_elapsed_count + 1;
                @(negedge clk);
            end


            // Verify data bits
            for (int i = 0; i < 8; i++) begin
                repeat (CLOCKS_PER_BIT) begin
                    tx_start = (cycles_elapsed_count == cycles_before_request);
                    if (tx_start) begin
                        tx_data = new_data;
                        injection_count = injection_count + 1;
                    end
                    if ({tx_serial, tx_busy, tx_done} !== {original_data[i], 1'b1, 1'b0}) begin
                        errors = errors + 1;
                        $display("FAIL Incorrect data bit D%0d transmitted at time %0t", i, $time);
                        $display("Expected: serial=%b busy=1 done=0", original_data[i]);
                        $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                    end

                    cycles_elapsed_count = cycles_elapsed_count + 1;
                    @(negedge clk);
                end
            end

            // Verify stop bit
            repeat (CLOCKS_PER_BIT) begin
                tx_start = (cycles_elapsed_count == cycles_before_request);
                if (tx_start) begin
                    tx_data = new_data;
                    injection_count = injection_count + 1;
                end
                if ({tx_serial, tx_busy, tx_done} !== 3'b110) begin
                    errors = errors + 1;
                    $display("FAIL Incorrect stop bit at time %0t", $time);
                    $display("Expected: serial=1 busy=1 done=0");
                    $display("Got: serial=%b busy=%b done=%b", tx_serial, tx_busy, tx_done);
                end

                cycles_elapsed_count = cycles_elapsed_count + 1;
                @(negedge clk);
            end

            // Explicitly clear tx_start once more incase we assert it in the final loop index
            tx_start = 1'b0;

            // Verify completion: TX_DONE should be high for one clock cycle
            if ({tx_serial, tx_busy, tx_done} !== 3'b101) begin
                errors = errors + 1;
                $display("FAIL: Incorrect completion at time %0t", $time);
            end
    

            @(negedge clk);

            // Verify the request was rejected and was not queued for transmission
            repeat (10) begin
                if ({tx_serial, tx_busy, tx_done} !== 3'b100) begin
                    errors = errors + 1;
                    $display("FAIL: Unexpected activity after UART transmission at time %0t", $time);
                end

                @(negedge clk);
            end
            cycles_elapsed_count = cycles_elapsed_count + 1;
            @(negedge clk);


            if (injection_count != 1) begin
                errors = errors + 1;
                $display("FAIL: Got more than 1 injection. Got %0d", injection_count);
            end
        end
    endtask

    always #(CLOCK_PERIOD / 2) clk = ~clk; // generate the 100 MHz Clock

    initial begin
        #(300 * FRAME_DURATION);
        $fatal(1, "Simulation timed out");
    end

    initial begin
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = '0;

        repeat (5) @(negedge clk);
        reset = 1'b0;

        repeat (5) @(negedge clk);

        for (int i = 0; i < 256; i++) begin
            check_uart_tx(i[7:0]);
        end

        // reset during START
        check_reset(8'h53, CLOCKS_PER_BIT / 2);
        check_uart_tx(8'hAA); // make sure we can get a successful transfer afterwards

        // reset during DATA
        check_reset(8'h53, 5 * CLOCKS_PER_BIT);
        check_uart_tx(8'h55);

        // Reset during STOP
        check_reset(8'h53, 9 * CLOCKS_PER_BIT + CLOCKS_PER_BIT / 2);
        check_uart_tx(8'hFF);

        // Attempt a transmission during START
        check_busy_request(8'h53, 8'hAC, CLOCKS_PER_BIT / 2);

        // Attempt a transmission during DATA
        check_busy_request(8'h53, 8'hAC, 5 * CLOCKS_PER_BIT);

        // Attempt a transmission during STOP
        check_busy_request(8'h53, 8'hAC, 9 * CLOCKS_PER_BIT  + CLOCKS_PER_BIT / 2);

        $display("========================================");
        $display("       UART TX VERIFICATION");
        $display("========================================");
        $display("Total Tests:     %0d", tests);
        $display("Errors detected: %0d", errors);
        $display("========================================");

        if (errors == 0 && tests == 265)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "VERIFICATION FAILED");

        $finish;
    end
endmodule
