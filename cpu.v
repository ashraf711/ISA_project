`timescale 1ns / 1ps

module cpu (
    input  wire        clk,
    input  wire        reset,

    
    output wire [15:0] pc,        // current PC
    output wire [15:0] instr      // current instruction
);

    // Program Counter
    wire [15:0] pc_value;
    wire [15:0] pc_plus_one;

    // Instruction from IMEM
    wire [15:0] instruction;

    // Control signals
    wire        reg_write;
    wire        mem_read;      // currently unused by DMEM, but kept for completeness
    wire        mem_write;
    wire [1:0]  mem_to_reg;
    wire        alu_src;
    wire [1:0]  reg_dst;
    wire        branch;
    wire        branch_type;
    wire        jump;
    wire        jump_reg;
    wire [2:0]  alu_control;
    wire        imm_type;      // 0 = sign-extend, 1 = zero-extend
    wire        is_j_type;     // 1 = J-type (use addr12 in sign_extend)
    wire        halt;
    wire        pc_write;

    // Instruction field decode
  
    wire [3:0] opcode = instruction[15:12];

    // Common source register (rs) is always bits [8:6]
    wire [2:0] rs    = instruction[8:6];

    // R-type fields
    wire [2:0] rd_R  = instruction[11:9];  // R-type destination
    wire [2:0] rt_R  = instruction[5:3];   // R-type second source

    // I-type 'rt' (destination / second source) is in bits [11:9]
    wire [2:0] rt_I  = instruction[11:9];

    // Helpers to choose how to read the second register
    wire is_branch = (opcode == 4'b0110) || (opcode == 4'b0111); // BEQ / BNE
    wire is_store  = (opcode == 4'b0101);                        // SW

    // For branches and store, use I-type rt ([11:9]) as second read register.
    // Otherwise (R-type, etc.), use R-type rt ([5:3]).
    wire [2:0] rf_read_reg2 = (is_branch || is_store) ? rt_I : rt_R;

    // Register file data
    wire [15:0] reg_data1;     // rs value
    wire [15:0] reg_data2;     // second source (rt_R or rt_I depending on opcode)
    reg  [2:0]  write_reg;     // selected destination register
    reg  [15:0] write_back_data;

    // ALU signals
    wire [15:0] alu_in_b;
    wire [15:0] alu_result;
    wire        alu_zero;
    wire        alu_negative;

    // Sign-extended immediate / J address
    wire [15:0] ext_value;     // output of sign_extend

    // Data memory
    wire [15:0] dmem_read_data;


    // Program Counter Unit

    pc_unit pc_inst (
        .clk        (clk),
        .reset      (reset),
        .pc_write   (pc_write),      // 0 when HALT, 1 otherwise

        .jump       (jump),
        .jump_reg   (jump_reg),

        .branch     (branch),
        .alu_zero   (alu_zero),
        .branch_type(branch_type),

        .jump_target(ext_value),     // when is_j_type=1 for J/JAL, ext_value is addr12
        .reg_target (reg_data1),     // JR uses rs as target
        .imm_offset (ext_value),     // when is_j_type=0 for branches, ext_value is imm6

        .pc_value   (pc_value),
        .pc_plus_one(pc_plus_one)
    );

    assign pc    = pc_value;      // debug output
    assign instr = instruction;   // debug output

 
    // Instruction Memory (IMEM)
   
    imem imem_inst (
        .address     (pc_value[9:0]),   // word address
        .instruction (instruction)
    );


    // Control Unit
   
    control_unit ctrl_inst (
        .instruction (instruction),

        .reg_write   (reg_write),
        .mem_read    (mem_read),
        .mem_write   (mem_write),
        .mem_to_reg  (mem_to_reg),
        .alu_src     (alu_src),
        .reg_dst     (reg_dst),
        .branch      (branch),
        .branch_type (branch_type),
        .jump        (jump),
        .jump_reg    (jump_reg),
        .alu_control (alu_control),
        .imm_type    (imm_type),
        .is_j_type   (is_j_type),
        .halt        (halt),
        .pc_write    (pc_write)
    );

    
    // Register File
 
    register_file rf_inst (
        .clk        (clk),
        .reset      (reset),
        .read_reg1  (rs),
        .read_reg2  (rf_read_reg2),
        .read_data1 (reg_data1),
        .read_data2 (reg_data2),
        .write_reg  (write_reg),
        .write_data (write_back_data),
        .reg_write  (reg_write)
    );

   
    // Sign / Zero Extension Unit
    //  - For I-type: ext_value = sign/zero-extended imm6
    //  - For J-type: ext_value = zero-extended addr12

    wire [5:0]  imm6   = instruction[5:0];
    wire [11:0] addr12 = instruction[11:0];

    sign_extend sext_inst (
        .imm6        (imm6),
        .addr12      (addr12),
        .imm_type    (imm_type),
        .is_j_type   (is_j_type),
        .extended_out(ext_value)
    );

 
    // ALU
    //  a  = rs
    //  b  = rt / immediate (controlled by alu_src)
  
    assign alu_in_b = (alu_src) ? ext_value : reg_data2;

    alu alu_inst (
        .a          (reg_data1),
        .b          (alu_in_b),
        .alu_control(alu_control),
        .result     (alu_result),
        .zero       (alu_zero),
        .negative   (alu_negative)
    );

    
    // Data Memory (DMEM)
    //  - Address comes from ALU result (for LW / SW)
    //  - For SW, write_data = reg_data2 which is rt_I for stores

    dmem dmem_inst (
        .clk        (clk),
        .address    (alu_result[9:0]),
        .write_data (reg_data2),     // store rt (correct rt chosen via rf_read_reg2)
        .mem_write  (mem_write),
        .read_data  (dmem_read_data)
    );

  
    // Register Destination MUX (reg_dst)
    //
    // reg_dst:
    //   00 use instruction[11:9] as rt (I-type)
    //   01 use instruction[11:9] as rd (R-type)
    //   10 write to R7 (JAL)
    //   11 write to R5 (LUI)
    //
    // Note: rt and rd share the same bit-field [11:9], so 00/01
    // both select instruction[11:9], just with different meaning.
  
    always @(*) begin
        case (reg_dst)
            2'b00: write_reg = instruction[11:9];  // rt (I-type)
            2'b01: write_reg = instruction[11:9];  // rd (R-type)
            2'b10: write_reg = 3'b111;             // r7 (RA) for JAL
            2'b11: write_reg = 3'b101;             // r5 (LUI constant register)
            default: write_reg = 3'b000;
        endcase
    end

 
    // Write-Back MUX (mem_to_reg)
    //
    // mem_to_reg:
    //   00 - ALU result      (R-type, ADDI, ORI, address calc)
    //   01 - DMEM data       (LW)
    //   10 - PC + 1          (JAL, write to R7)
    //   11 - LUI constant    (LUI, write to R5)
    //
    // LUI constant as defined: {addr12[11:2], 6'b000000}
  
    wire [15:0] lui_const = {instruction[11:2], 6'b000000};

    always @(*) begin
        case (mem_to_reg)
            2'b00: write_back_data = alu_result;
            2'b01: write_back_data = dmem_read_data;
            2'b10: write_back_data = pc_plus_one;
            2'b11: write_back_data = lui_const;
            default: write_back_data = 16'h0000;
        endcase
    end

endmodule
