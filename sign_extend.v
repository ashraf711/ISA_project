`timescale 1ns / 1ps

module sign_extend (
    // Inputs
    input  wire [5:0]  imm6,          // 6-bit immediate from I-type
    input  wire [11:0] addr12,        // 12-bit address from J-type
    input  wire        imm_type,      // 0 = sign-extend, 1 = zero-extend
    input  wire        is_j_type,     // 1 = J-type instruction (use addr12)
    
    // Outputs
    output wire [15:0] extended_out   // 16-bit extended value
);

    // Internal signals
    reg [15:0] extended_imm;
    
    // Extension logic
    always @(*) begin
        if (is_j_type) begin
            // J-type: zero-extend 12-bit address to 16-bit
            // J, JAL, LUI use this
            extended_imm = {4'b0, addr12};  // addr12 is already 12 bits
        end else begin
            // I-type: extend 6-bit immediate based on type
            if (imm_type == 1'b0) begin
                // Sign-extension: copy MSB (imm6[5]) to bits 15:6
                extended_imm = {{10{imm6[5]}}, imm6};
            end else begin
                // Zero-extension: set bits 15:6 to 0
                extended_imm = {10'b0, imm6};
            end
        end
    end
    
    assign extended_out = extended_imm;
    

endmodule