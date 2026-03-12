`timescale 1ns / 1ps

module pc_unit (
    input  wire        clk,          // Clock
    input  wire        reset,        // Synchronous reset (active high)
    input  wire        pc_write,     // PC write enable (1 = update PC)
    
    // Control signals
    input  wire        jump,         // J or JAL instruction
    input  wire        jump_reg,     // JR instruction
    input  wire        branch,       // Branch instruction (BEQ/BNE)
    input  wire        alu_zero,     // ALU zero flag for BEQ/BNE
    input  wire        branch_type,  // 0 = BEQ, 1 = BNE
    
    // Targets
    input  wire [15:0] jump_target,  // Absolute address (zero-extended addr12)
    input  wire [15:0] reg_target,   // Register value (JR target)
    input  wire [15:0] imm_offset,   // Sign-extended branch offset (imm6)
    
    // Outputs
    output reg  [15:0] pc_value,     // Current PC
    output wire [15:0] pc_plus_one   // PC + 1 (for JAL, etc.)
);

    // Internal signals
    wire [15:0] next_pc;
    wire        branch_taken;
    wire [15:0] branch_target;
    
    // PC + 1 (word-addressed)
    assign pc_plus_one = pc_value + 16'd1;
    
    // Branch target: PC+1 + sign-extended offset
    assign branch_target = pc_plus_one + imm_offset;
    
    // Branch decision logic
    // BEQ: branch if zero flag = 1
    // BNE: branch if zero flag = 0
    assign branch_taken = branch && (
        (branch_type == 1'b0 && alu_zero == 1'b1) ||  // BEQ and zero
        (branch_type == 1'b1 && alu_zero == 1'b0)     // BNE and not zero
    );
    
    // Next PC selection (combinational)
    assign next_pc =
        (jump_reg)     ? reg_target    :  // JR
        (jump)         ? jump_target   :  // J/JAL
        (branch_taken) ? branch_target :  // BEQ/BNE taken
                         pc_plus_one;     // Default: PC + 1
    
    // PC register with synchronous reset and write enable
    always @(posedge clk) begin
        if (reset) begin
            pc_value <= 16'b0;
        end else if (pc_write) begin
            pc_value <= next_pc;
        end
    end

    
    always @(posedge clk) begin
        if (!reset && pc_write) begin
            $display("[PC] %0t: PC <= %0d (0x%04h), branch_taken=%b, jump=%b, jr=%b",
                     $time, next_pc, next_pc, branch_taken, jump, jump_reg);
        end
    end

endmodule
