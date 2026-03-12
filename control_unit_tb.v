`timescale 1ns / 1ps

module control_unit_tb;

    // DUT inputs
    reg  [15:0] instruction;

    // DUT outputs
    wire        reg_write;
    wire        mem_read;
    wire        mem_write;
    wire [1:0]  mem_to_reg;
    wire        alu_src;
    wire [1:0]  reg_dst;
    wire        branch;
    wire        branch_type;
    wire        jump;
    wire        jump_reg;
    wire [2:0]  alu_control;
    wire        imm_type;
    wire        is_j_type;
    wire        halt;
    wire        pc_write;

    // Instantiate DUT
    control_unit dut (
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

    // Pretty-print task
    task print_ctrl;
        input [127:0] name;
        begin
            #1; // small delay to let combinational logic settle
            $display("--------------------------------------------------");
            $display("%s", name);
            $display("  instruction = 0x%04h", instruction);
            $display("  reg_write   = %b",   reg_write);
            $display("  reg_dst     = %b",   reg_dst);
            $display("  mem_read    = %b",   mem_read);
            $display("  mem_write   = %b",   mem_write);
            $display("  mem_to_reg  = %b",   mem_to_reg);
            $display("  alu_src     = %b",   alu_src);
            $display("  alu_control = %b",   alu_control);
            $display("  imm_type    = %b",   imm_type);
            $display("  is_j_type   = %b",   is_j_type);
            $display("  branch      = %b",   branch);
            $display("  branch_type = %b",   branch_type);
            $display("  jump        = %b",   jump);
            $display("  jump_reg    = %b",   jump_reg);
            $display("  halt        = %b",   halt);
            $display("  pc_write    = %b",   pc_write);
            $display("--------------------------------------------------\n");
        end
    endtask

    initial begin
        // VCD dump 
        $dumpfile("control_unit_waveforms.vcd");
        $dumpvars(0, control_unit_tb);

        $display("===============================================");
        $display("         Control Unit Testbench");
        $display("===============================================");

        // Default instruction (NOP / unknown opcode)
        instruction = 16'h0000;
        print_ctrl("NOP / default (R-type ADD with all zeros)");

        // ----- R-type examples -----
        // Format: [15:12]=opcode, [11:9]=rd, [8:6]=rs, [5:3]=rt, [2:0]=funct

        // ADD r1, r2, r3: opcode=0000, funct=000
        instruction = {4'b0000, 3'b001, 3'b010, 3'b011, 3'b000};
        print_ctrl("R-type: ADD r1, r2, r3");

        // SUB r4, r1, r2: funct=001
        instruction = {4'b0000, 3'b100, 3'b001, 3'b010, 3'b001};
        print_ctrl("R-type: SUB r4, r1, r2");

        // AND r2, r3, r4: funct=010
        instruction = {4'b0000, 3'b010, 3'b011, 3'b100, 3'b010};
        print_ctrl("R-type: AND r2, r3, r4");

        // OR r3, r4, r5: funct=011
        instruction = {4'b0000, 3'b011, 3'b100, 3'b101, 3'b011};
        print_ctrl("R-type: OR r3, r4, r5");

        // SLT r1, r2, r3: funct=100
        instruction = {4'b0000, 3'b001, 3'b010, 3'b011, 3'b100};
        print_ctrl("R-type: SLT r1, r2, r3");

        // JR r7: opcode=0000, funct=101, rs = r7, rd/rt don't care
        instruction = {4'b0000, 3'b000, 3'b111, 3'b000, 3'b101};
        print_ctrl("R-type: JR r7");

        // ----- I-type examples -----
        // Format: [15:12]=opcode, [11:9]=rt, [8:6]=rs, [5:0]=imm6

        // ADDI r1, r2, +5
        instruction = {4'b0001, 3'b001, 3'b010, 6'b000101};
        print_ctrl("I-type: ADDI r1, r2, 5");

        // ORI r3, r4, 0x1F
        instruction = {4'b0010, 3'b011, 3'b100, 6'b011111};
        print_ctrl("I-type: ORI r3, r4, 0x1F");

        // LW r2, -4(r3) → imm6 = 6'b111100 (-4)
        instruction = {4'b0100, 3'b010, 3'b011, 6'b111100};
        print_ctrl("I-type: LW r2, -4(r3)");

        // SW r4, 8(r5) → imm6 = 6'b001000 (+8)
        instruction = {4'b0101, 3'b100, 3'b101, 6'b001000};
        print_ctrl("I-type: SW r4, 8(r5)");

        // BEQ r1, r2, +3
        // opcode=0110, [11:9]=unused(000), [8:6]=rs, [5:3]=rt, [2:0]=imm[2:0]
        instruction = {4'b0110, 3'b000, 3'b001, 3'b010, 3'b011}; // imm = 3
        print_ctrl("Branch: BEQ r1, r2, +3");

        // BNE r3, r4, -2 (imm = 6'b111110 = -2)
        instruction = {4'b0111, 3'b000, 3'b011, 3'b100, 3'b110}; // imm low bits = 110
        print_ctrl("Branch: BNE r3, r4, -2");

        // ----- J-type examples -----
        // Format: [15:12]=opcode, [11:0]=addr12

        // LUI: opcode=0011, addr12=0x2A4
        instruction = {4'b0011, 12'h2A4};
        print_ctrl("J-type: LUI (addr12=0x2A4)");

        // J to 0x155
        instruction = {4'b1000, 12'h155};
        print_ctrl("J-type: J 0x0155");

        // JAL to 0x200
        instruction = {4'b1001, 12'h200};
        print_ctrl("J-type: JAL 0x0200");

        // ----- HALT -----
        instruction = {4'b1010, 12'h000};
        print_ctrl("HALT");

        $display("===============================================");
        $display("        Control Unit Testbench Done");
        $display("===============================================");

        #50;
        $finish;
    end

endmodule
