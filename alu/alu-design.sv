// Code your design here
// 8-Bit Arithmetic Logic Unit Design

module Adder (
  input [7:0] A,
  input [7:0] B,
  output [7:0] result,
  output carry
);
 
  wire [8:0] sum;
  
  assign sum = A + B;
  
  assign result = sum[7:0];
  assign carry = sum[8];

endmodule

module Subtractor (
  input [7:0] A,
  input [7:0] B,
  output [7:0] result,
  output borrow
);
  
  wire [8:0] subtraction;
  
  assign subtraction = A - B;
  assign result = subtraction[7:0];
  assign borrow = subtraction[8];

endmodule

module AND (
  input [7:0] A,
  input [7:0] B,
  output [7:0] result
);

  assign result = A & B;

endmodule

module OR (
  input [7:0] A,
  input [7:0] B,
  output [7:0] result
);

  assign result = A | B;

endmodule

module XOR (
  input [7:0] A,
  input [7:0] B,
  output [7:0] result
);

  assign result = A ^ B;

endmodule

module multiplexer(
  input [7:0] add_result,
  input [7:0] sub_result,
  input [7:0] and_result,
  input [7:0] or_result,
  input [7:0] xor_result,
  input [2:0] opcode, // Which operation we will do
  output reg [7:0] result // Final combinational output of our desired operation
);
  
  always @(*) begin
    case (opcode)
      3'b000: result = add_result;
      3'b001: result = sub_result;
      3'b010: result = and_result;
      3'b011: result = or_result;
      3'b100: result = xor_result;
      default: result = 8'b0;
    endcase
  end

endmodule

module ALU_top_module (
  input [7:0] A,
  input [7:0] B,
  input [2:0] opcode,
  output [7:0] result,
  output carry,
  output zero,
  output negative,
  output overflow
);
  
  // Internal Wires
  wire [7:0] add_result;
  wire [7:0] sub_result;
  wire [7:0] and_result;
  wire [7:0] or_result;
  wire [7:0] xor_result;
  wire add_carry;
  wire sub_borrow;
  wire add_overflow;
  wire sub_overflow;

  // Assing our carry if there's an addition or subtraction opcode
  assign carry = opcode == 3'b000 ? add_carry :
                  opcode == 3'b001 ? sub_borrow :
                                      1'b0;

  assign zero = (result == 8'b00000000);

  assign negative = result[7];

  assign add_overflow = (~A[7] & ~B[7] & result[7]) |
                        (A[7] & B[7] & ~result[7]);

  assign sub_overflow = (A[7] & ~B[7] & ~result[7]) |
                        (~A[7] & B[7] & result[7]);

  assign overflow = opcode == 3'b000 ? add_overflow :
                    opcode == 3'b001 ? sub_overflow :
                                        1'b0;

  // Module instantiations
  Adder adder_inst(
    .A(A),
    .B(B),
    .result(add_result),
    .carry(add_carry)
  );

  Subtractor sub_inst(
    .A(A),
    .B(B),
    .result(sub_result),
    .borrow(sub_borrow)
  );

  AND and_inst(
    .A(A),
    .B(B),
    .result(and_result)
  );

  OR or_inst(
    .A(A),
    .B(B),
    .result(or_result)
  );

  XOR xor_inst(
    .A(A),
    .B(B),
    .result(xor_result)
  );

  // Multiplexer instantiation
  multiplexer mult_inst(
    .add_result(add_result),
    .sub_result(sub_result),
    .and_result(and_result),
    .or_result(or_result),
    .xor_result(xor_result),
    .opcode(opcode),
    .result(result)
  );

endmodule
