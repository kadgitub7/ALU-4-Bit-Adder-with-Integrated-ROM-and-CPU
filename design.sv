
module alu4Bit (
  // these are the ports of the FPGA
  input  [3:0] Input_A,// These are the operands(the values that we are running operations on) These are all 4 bit(0,1,2,3)
  input  [3:0] Input_B,
  input  [3:0] ALU_Sel,// this is the selector and this is what determines what operand we need to run
  output [3:0] ALU_Output,
  output       Carryout// when adding subtracting binary numbers you can have carry out when you do for instance 1+1 = 2, which results in 10, needing the extra bit
);
  reg [3:0] ALU_Result;// This is the result, but is a temperary variable
  wire [4:0] tmp;// This is a wire or a connection between two components in the FPGA

  assign tmp = {1'b0, Input_A} + {1'b0, Input_B};// we are making tmp a combination of two five bit numbers. A and B, the inputs are getting an extra bit 0 concatinated to the left side.
  assign Carryout = tmp[4];// we are then assigning the last bit of tmp which is the values provided by the concatenation to Carryout
  assign ALU_Output = ALU_Result;// internally ALUResult will be processed and ALU_Output is the final output variable, therefore ALUResult is a temporary variable

  always @(*) // this is a way to select all the operation options
    begin
    	case (ALU_Sel)
      	4'b0000: ALU_Result = Input_A + Input_B;         // Addition
      	4'b0001: ALU_Result = Input_A - Input_B;         // Subtraction
      	4'b0010: ALU_Result = Input_A * Input_B;         // Multiplication
      	4'b0011: ALU_Result = Input_B != 0 ? Input_A / Input_B : 4'b0000; // Division with 0 protection
      	4'b0100: ALU_Result = Input_A << 1;              // Logical Left Shift
      	4'b0101: ALU_Result = Input_A >> 1;              // Logical Right Shift
      	4'b0110: ALU_Result = {Input_A[2:0], Input_A[3]}; // Rotate left
      	4'b0111: ALU_Result = {Input_A[0], Input_A[3:1]}; // Rotate right
      	4'b1000: ALU_Result = Input_A & Input_B;         // AND
      	4'b1001: ALU_Result = Input_A | Input_B;         // OR
      	4'b1010: ALU_Result = Input_A ^ Input_B;         // XOR
      	4'b1011: ALU_Result = ~(Input_A | Input_B);      // NOR
      	4'b1100: ALU_Result = ~(Input_A & Input_B);      // NAND
      	4'b1101: ALU_Result = ~(Input_A ^ Input_B);      // XNOR
        4'b1110: ALU_Result = (Input_A > Input_B) ? 4'd1 : 4'd0; // Greater than this is the way to do a conditional statement where the first statement after the ? will be executed if the statement is true else the second(4 bit decimal number is what is being depicted by 4'd)
      	4'b1111: ALU_Result = (Input_A == Input_B) ? 4'd1 : 4'd0; // Equal
      	default: ALU_Result = 4'b0000;
    	endcase
  	end
endmodule