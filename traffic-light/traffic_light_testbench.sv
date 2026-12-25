`timescale 1ns/1ps

module tb;
    reg clk = 1'b0;
    reg reset = 1'b1;
    wire [1:0] q;

    traffic_light_top dut (
        .clk(clk),
        .reset(reset),
        .q(q)
    );

    // Toggle every 5 ns: one full clock cycle takes 10 ns.
    always #5 clk = ~clk;

    // Independent expected behavior for automatic checking.
    integer expected_count = 0;
    reg [1:0] expected_state = 2'b00;
    integer checks = 0;

    always @(posedge clk) begin
        if (reset) begin
            expected_count = 0;
            expected_state = 2'b00;
        end else if (expected_count == 4) begin
            expected_count = 0;
            case (expected_state)
                2'b00: expected_state = 2'b01;
                2'b01: expected_state = 2'b10;
                default: expected_state = 2'b00;
            endcase
        end else begin
            expected_count = expected_count + 1;
        end

        // Let the DUT's nonblocking assignments finish before checking.
        #1;
        if (q !== expected_state)
            $fatal(1, "State mismatch at %0t: expected %b, got %b",
                   $time, expected_state, q);
        if (dut.timer.count !== expected_count[2:0])
            $fatal(1, "Counter mismatch at %0t", $time);
        if (dut.advance_wire !== (expected_count == 4))
            $fatal(1, "Advance mismatch at %0t", $time);
        checks = checks + 1;
    end

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb);

        // Change reset on falling edges, away from sampling edges.
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // Exercise a full color sequence and additional transitions.
        repeat (24) @(negedge clk);

        // At this point advance is high: reset must take priority.
        reset = 1'b1;
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // Check that timing and the color sequence restart correctly.
        repeat (16) @(negedge clk);

        $display("PASS: %0d clock-edge checks; reset, five-cycle timing, state sequence and restart.", checks);
        $finish;
    end

    // Stop if a future edit accidentally prevents normal completion.
    initial begin
        #1000;
        $fatal(1, "Simulation timed out");
    end
endmodule
