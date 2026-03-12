`timescale 1ns / 1ps

module control_unit (
    // Inputs
    input  wire [15:0] instruction, // Full 16-bit instruction
    
    // Outputs - Main Control Signals
    output reg         reg_write,
    output reg         mem_read,
    output reg         mem_write,
    output reg [1:0]   mem_to_reg,   // 00=ALU, 01=DMEM, 10=PC+1, 11=LUI constant
    output reg         alu_src,      // 0=reg, 1=imm
    output reg [1:0]   reg_dst,      // 00=rt, 01=rd, 10=R7, 11=R5
    output reg         branch,
    output reg         branch_type,  // 0=BEQ, 1=BNE
    output reg         jump,         // J, JAL
    output reg         jump_reg,     // JR
    output reg [2:0]   alu_control,  // Direct ALU control
    output reg         imm_type,     // 0=sign-extend imm6, 1=zero-extend imm6
    output reg         is_j_type,    // 1=use addr12 (J/JAL/LUI), 0=use imm6
    output reg         halt,
    output reg         pc_write      // 0 for HALT, 1 otherwise
);

    // Extract instruction fields
    wire [3:0] opcode = instruction[15:12];
    wire [2:0] funct  = instruction[2:0];

    // ALU Control Codes 
    localparam [2:0] 
        ALU_ADD = 3'b000,
        ALU_SUB = 3'b001,
        ALU_AND = 3'b010,
        ALU_OR  = 3'b011,
        ALU_SLT = 3'b100;

    // Main decode logic
    always @(*) begin
        reg_write   = 1'b0;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        mem_to_reg  = 2'b00;   // ALU result
        alu_src     = 1'b0;    // use register operand
        reg_dst     = 2'b00;   // rt
        branch      = 1'b0;
        branch_type = 1'b0;    // BEQ by default
        jump        = 1'b0;
        jump_reg    = 1'b0;
        alu_control = ALU_ADD; 
        imm_type    = 1'b0;    // sign-extend imm6
        is_j_type   = 1'b0;    // use imm6 (I-type) by default
        halt        = 1'b0;
        pc_write    = 1'b1;    // PC normally updates

        case (opcode)
            // R-type (opcode 0000) 
            4'b0000: begin
                case (funct)
                    // ADD
                    3'b000: begin
                        reg_write   = 1'b1;
                        reg_dst     = 2'b01;      // rd
                        alu_control = ALU_ADD;
                    end
                    // SUB
                    3'b001: begin
                        reg_write   = 1'b1;
                        reg_dst     = 2'b01;
                        alu_control = ALU_SUB;
                    end
                    // AND
                    3'b010: begin
                        reg_write   = 1'b1;
                        reg_dst     = 2'b01;
                        alu_control = ALU_AND;
                    end
                    // OR
                    3'b011: begin
                        reg_write   = 1'b1;
                        reg_dst     = 2'b01;
                        alu_control = ALU_OR;
                    end
                    // SLT
                    3'b100: begin
                        reg_write   = 1'b1;
                        reg_dst     = 2'b01;
                        alu_control = ALU_SLT;
                    end
                    // JR (jump register)
                    3'b101: begin
                        jump_reg = 1'b1;   // PC = rs (handled in PC unit)
                        // No register write
                    end
                    default: begin
                        // Unknown funct, treat as NOP
                    end
                endcase
            end

            // ADDI
            4'b0001: begin
                reg_write   = 1'b1;
                reg_dst     = 2'b00;      // rt
                alu_src     = 1'b1;       // use immediate
                alu_control = ALU_ADD;
                imm_type    = 1'b0;       // sign-extend imm6
            end

            // ORI 
            4'b0010: begin
                reg_write   = 1'b1;
                reg_dst     = 2'b00;      // rt
                alu_src     = 1'b1;       // use immediate
                alu_control = ALU_OR;
                imm_type    = 1'b1;       // zero-extend imm6
            end

            // LUI 
            // r5 = {addr12[11:2], 6'b000000}
            4'b0011: begin
                reg_write   = 1'b1;
                reg_dst     = 2'b11;      // R5 (we’ll map 2'b11 -> 3'b101 in datapath)
                mem_to_reg  = 2'b11;      // Select LUI constant as write-back source
                is_j_type   = 1'b1;       // Use addr12 bits (instruction[11:0])
                // imm_type doesn’t matter here
                // ALU is not used for LUI; value is built in datapath
            end

            //  LW
            4'b0100: begin
                reg_write   = 1'b1;
                reg_dst     = 2'b00;      // rt
                mem_read    = 1'b1;
                mem_to_reg  = 2'b01;      // from DMEM
                alu_src     = 1'b1;       // rs + imm
                alu_control = ALU_ADD;
                imm_type    = 1'b0;       // sign-extend offset
            end

            // SW
            4'b0101: begin
                mem_write   = 1'b1;
                alu_src     = 1'b1;       // rs + imm
                alu_control = ALU_ADD;
                imm_type    = 1'b0;       // sign-extend offset
                // no register write
            end

            // BEQ 
            4'b0110: begin
                branch      = 1'b1;
                branch_type = 1'b0;       // 0 = BEQ
                alu_control = ALU_SUB;    // compare rs - rt
                imm_type    = 1'b0;       // sign-extend branch offset
                // PC unit will use branch, branch_type, alu_zero
            end

            //  BNE 
            4'b0111: begin
                branch      = 1'b1;
                branch_type = 1'b1;       // 1 = BNE
                alu_control = ALU_SUB;    // compare rs - rt
                imm_type    = 1'b0;
            end

            // J 
            4'b1000: begin
                jump      = 1'b1;
                is_j_type = 1'b1;         // use addr12 as jump target
                // no reg write
            end

            //  JAL 
            4'b1001: begin
                jump       = 1'b1;
                is_j_type  = 1'b1;        // use addr12 as jump target
                reg_write  = 1'b1;
                reg_dst    = 2'b10;       // write to R7 (return address)
                mem_to_reg = 2'b10;       // write PC+1
            end

            // HALT 
            4'b1010: begin
                halt      = 1'b1;
                pc_write  = 1'b0;         // freeze PC
                // all other control signals already 0
            end

            default: begin
                // Unknown opcode, NOP
            end
        endcase
    end

endmodule
