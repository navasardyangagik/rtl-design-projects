// 8-Bit ALU - Self-Checking Testbench - ALL 524,288 input combinations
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

    // Loop variables
    integer i;
    integer j;
    integer op;

    // Reference model
    integer signed_A;
    integer signed_B;
    integer signed_result;
    
    reg[7:0] expected_result;
    reg expected_carry;
    reg expected_zero;
    reg expected_negative;
    reg expected_overflow;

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
            end
        end
    endtask

    initial begin
        $display("========================================");
        $display("       8-BIT ALU VERIFICATION");
        $display("========================================");

        for (op = 0; op < 8; op = op + 1) begin
            for (i = 0; i < 256; i = i + 1) begin
                for (j = 0; j < 256; j = j + 1) begin
                    
                    // Convert operands to signed integers
                    signed_A = $signed(i[7:0]);
                    signed_B = $signed(j[7:0]);

                    // Default flags
                    expected_carry = 0;
                    expected_overflow = 0;

                    // Calculate Expected Result
                    case (op)
                        0: begin // ADD
                            expected_result = i + j;
                            expected_carry = (i + j > 255);
                            signed_result = signed_A + signed_B;
                            expected_overflow = signed_result > 127 || signed_result < -128;
                        end
                        1: begin // SUBTRACT
                            expected_result = i - j;
                            expected_carry = (i - j < 0); // or (i < j)
                            signed_result = signed_A - signed_B;
                            expected_overflow = signed_result > 127 || signed_result < -128;
                        end
                        2: begin // AND
                            expected_result = i & j;
                        end
                        3: begin // OR
                            expected_result = i | j;
                        end
                        4: begin // XOR
                            expected_result = i ^ j;
                        end
                        default: begin
                            expected_result = 8'b0;
                        end
                    endcase
                    // Calculate Expected Flags
                    expected_zero = (expected_result == 0);
                    expected_negative = expected_result[7];
                    
                    // Call check_alu task
                    check_alu(i[7:0], j[7:0], op[2:0], expected_result, {expected_carry, expected_zero, expected_negative, expected_overflow});

                end
            end
            
            $display("Completed opcode %03b | Errors: %0d", op[2:0], errors);
        end

        // Verification summary
        $display("========================================");
        $display("Total tests: %0d", tests);
        $display("Passed:      %0d", tests - errors);
        $display("Failed:      %0d", errors);
        $display("========================================");

        if (errors == 0 && tests == 524288)
            $display("ALL TESTS PASSED");
        else
            $fatal(1, "VERIFICATION FAILED");

        $finish;

    end

endmodule
