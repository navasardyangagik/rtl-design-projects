// Stimulus-Only Testbench with Waveform-Based Verification
`timescale 1ns/1ps

module tb;
    reg [7:0] A;
    reg [7:0] B;
    reg [2:0] opcode;

    wire [7:0] result;
    wire carry;
    wire zero;
    wire negative;
    wire overflow;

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

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb);

        // Addition - No Overflow
        A = 8'd5;
        B = 8'd3;
        opcode = 3'b000;
        #10;

        // Subtraction - No Overflow
        A = 8'd10;
        B = 8'd50;
        opcode = 3'b001;
        #10;

        // AND
        A = 8'b10101010;
        B = 8'b01010101;
        opcode = 3'b010;
        #10;

        // OR
        A = 8'b10101010;
        B = 8'b01010101;
        opcode = 3'b011;
        #10;

        // XOR
        A = 8'b11110000;
        B = 8'b11111111;
        opcode = 3'b100;
        #10;

        // Addition - Overflow
        A = 8'd120;
        B = 8'd9;
        opcode = 3'b000;
        #10;

        // Subtraction - Overflow
        A = -8'd120;
        B = 8'd10;
        opcode = 3'b001;
        #10;

        $finish;
        // Addition - Unsigned carry and zero
        A = 8'd255;
        B = 8'd1;
        opcode = 3'b000;
        #10;

        // Addition - Unsigned carry only
        A = 8'd200;
        B = 8'd100;
        opcode = 3'b000;
        #10;

        // Addition - Signed overflow without carry
        A = 8'd127;
        B = 8'd1;
        opcode = 3'b000;
        #10;
        
        // Addition - Both carry and signed overflow
        A = 8'd128;
        B = 8'd128;
        opcode = 3'b000;
        #10;

        // Subtraction - Borrow and negative
        A = 8'd3;
        B = 8'd5;
        opcode = 3'b001;
        #10;

        // Subtraction - Borrow
        A = 8'd0;
        B = 8'd1;
        opcode = 3'b001;
        #10;

        // Subtraction - Zero without borrow
        A = 8'd5;
        B = 8'd5;
        opcode = 3'b001;
        #10;
    end
endmodule
