// 8-Bit ALU - Self-Checking Testbench
`timescale 1ns/1ps

module tb;

    // Testbench inputs
    reg [7:0] A;
    reg [7:0] B;
    reg [2:0] opcode;

    // DUT outputs
    wire [7:0] result;
    wire carry;
    wire zero;
    wire negative;
    wire overflow;

    // Device Under Test
    ALU_top_module dut(
        .A(A),
        .B(B),
        .opcode(opcode),
        .result(result),
        .carry(carry),
        .zero(zero),
        .negative(negative),
        .overflow(overflow)
    );

    // Verification counters
    integer tests = 0;
    integer errors = 0;

    // Reusable verification task
    task automatic check_alu;
        input [7:0] test_A;
        input [7:0] test_B;
        input [2:0] test_opcode;
        input [7:0] expected_result;
        input [3:0] expected_flags; // CZNV

        begin
            // Apply stimulus
            A = test_A;
            B = test_B;
            opcode = test_opcode;

            #10;

            tests = tests + 1;

            // Compare actual and expected outputs
            if ({result, carry, zero, negative, overflow}
                !== {expected_result, expected_flags}) begin

                errors = errors + 1;

                $display("FAIL: Test %0d", tests);
                $display("A=%0d B=%0d Opcode=%b",
                         A, B, opcode);

                $display("Expected: %0d CZNV: %b",
                         expected_result, expected_flags);

                $display("Got:      %0d CZNV: %b",
                         result, {carry, zero, negative, overflow});

            end else begin

                $display("PASS: Test %0d | A=%0d B=%0d Opcode=%b Result=%0d CZNV=%b",
                         tests, A, B, opcode, result,
                         {carry, zero, negative, overflow});

            end
        end
    endtask

    initial begin

        // Waveform generation
        $dumpfile("dump.vcd");
        $dumpvars(0, tb);

        $display("========================================");
        $display("       8-BIT ALU VERIFICATION");
        $display("========================================");

        // Arguments: A, B, Opcode, Expected Result, CZNV

        // Addition - No overflow
        check_alu(8'd5, 8'd3, 3'b000, 8'd8, 4'b0000);

        // Subtraction - Borrow without signed overflow
        check_alu(8'd10, 8'd50, 3'b001, 8'd216, 4'b1010);

        // Bitwise AND
        check_alu(8'b10101010, 8'b01010101,
                  3'b010, 8'b00000000, 4'b0100);

        // Bitwise OR
        check_alu(8'b10101010, 8'b01010101,
                  3'b011, 8'b11111111, 4'b0010);

        // Bitwise XOR
        check_alu(8'b11110000, 8'b11111111,
                  3'b100, 8'b00001111, 4'b0000);

        // Addition - Signed overflow
        check_alu(8'd120, 8'd9, 3'b000, 8'd129, 4'b0011);

        // Subtraction - Signed overflow
        check_alu(-8'd120, 8'd10, 3'b001, 8'd126, 4'b0001);

        // Addition - Unsigned carry and zero
        check_alu(8'd255, 8'd1, 3'b000, 8'd0, 4'b1100);

        // Addition - Unsigned carry only
        check_alu(8'd200, 8'd100, 3'b000, 8'd44, 4'b1000);

        // Addition - Signed overflow without carry
        check_alu(8'd127, 8'd1, 3'b000, 8'd128, 4'b0011);

        // Addition - Carry and signed overflow
        check_alu(8'd128, 8'd128, 3'b000, 8'd0, 4'b1101);

        // Subtraction - Borrow and negative
        check_alu(8'd3, 8'd5, 3'b001, 8'd254, 4'b1010);

        // Subtraction - Borrow
        check_alu(8'd0, 8'd1, 3'b001, 8'd255, 4'b1010);

        // Subtraction - Zero without borrow
        check_alu(8'd5, 8'd5, 3'b001, 8'd0, 4'b0100);

        // Reserved opcodes
        check_alu(8'd10, 8'd5, 3'b101, 8'd0, 4'b0100);
        check_alu(8'd10, 8'd5, 3'b110, 8'd0, 4'b0100);
        check_alu(8'd10, 8'd5, 3'b111, 8'd0, 4'b0100);

        // Verification summary
        $display("========================================");
        $display("Total tests: %0d", tests);
        $display("Passed:      %0d", tests - errors);
        $display("Failed:      %0d", errors);
        $display("========================================");

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "VERIFICATION FAILED");

        $finish;

    end

endmodule
