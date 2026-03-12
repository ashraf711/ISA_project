`timescale 1ns / 1ps

// 16-bit ALU
// Supports: ADD, SUB, AND, OR, SLT (signed)
// Outputs: result, zero flag, negative flag

module alu(
    input  wire [15:0] a,           // Input operand A
    input  wire [15:0] b,           // Input operand B  
    input  wire [2:0]  alu_control, // Operation selector
    output reg  [15:0] result,      // ALU result
    output wire        zero,        // Zero flag (result == 0)
    output wire        negative     // Negative flag (result < 0)
);

    // ALU Control Codes
    localparam [2:0] 
        ALU_ADD = 3'b000,
        ALU_SUB = 3'b001,
        ALU_AND = 3'b010,
        ALU_OR  = 3'b011,
        ALU_SLT = 3'b100;

    // Internal signals (17 bits to allow natural carry/overflow in ADD/SUB,
    // even though we don't export a carry flag)
    wire [16:0] add_result;
    wire [16:0] sub_result;
    
    // Perform addition and subtraction with extra bit
    assign add_result = {1'b0, a} + {1'b0, b};
    assign sub_result = {1'b0, a} - {1'b0, b};
    
    // ALU Operation
    always @(*) begin
        case (alu_control)
            ALU_ADD: result = add_result[15:0];                    // ADD
            ALU_SUB: result = sub_result[15:0];                    // SUB
            ALU_AND: result = a & b;                               // AND
            ALU_OR:  result = a | b;                               // OR
            ALU_SLT: result = ($signed(a) < $signed(b)) ?          // SLT (signed)
                            16'd1 : 16'd0;
            default: result = 16'b0;                               
        endcase
    end
    
    // Flag Generation
    assign zero     = (result == 16'b0); // Used for BEQ/BNE
    assign negative = result[15];        // MSB indicates sign in 2's complement

endmodule
