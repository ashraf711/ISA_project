`timescale 1ns / 1ps

module pc_unit_tb;
    // Testbench signals
    reg clk, reset, pc_write;
    reg jump, jump_reg, branch, branch_type;
    reg alu_zero;
    reg [15:0] jump_target, reg_target, imm_offset;
    wire [15:0] pc_value, pc_plus_one;
    
    // Instantiate PC Unit
    pc_unit uut (
        .clk(clk), .reset(reset), .pc_write(pc_write),
        .jump(jump), .jump_reg(jump_reg),
        .branch(branch), .alu_zero(alu_zero), .branch_type(branch_type),
        .jump_target(jump_target), .reg_target(reg_target), .imm_offset(imm_offset),
        .pc_value(pc_value), .pc_plus_one(pc_plus_one)
    );
    
    // Clock generation (50 MHz)
    always #10 clk = ~clk;
    
    // Test task
    task test_step;
        input [100:0] test_name;
        input [15:0]  expected_pc;
        begin
            @(posedge clk);
            #5; // Wait for PC to update
            if (pc_value === expected_pc) begin
                $display("Correct %s: PC = %0d", test_name, pc_value);
            end else begin
                $display("Incorrect %s: PC = %0d (expected %0d)", 
                         test_name, pc_value, expected_pc);
            end
        end
    endtask
    
    initial begin
        // Initialize VCD dump
        $dumpfile("pc_unit_waveforms.vcd");
        $dumpvars(0, pc_unit_tb);
        
        
        $display("\n Program Counter Unit Testbench \n");

        
        // Initialize
        clk        = 0;
        reset      = 1;
        pc_write   = 1;
        jump       = 0;
        jump_reg   = 0;
        branch     = 0;
        alu_zero   = 0;
        branch_type= 0;
        jump_target= 0;
        reg_target = 0;
        imm_offset = 0;
        
        // Apply reset (synchronous)
        #20;        
        reset = 0;
        
        $display("\n--- Test 1: Sequential Execution (PC+1) ---");
        test_step("Reset state", 16'd0);
        test_step("PC+1",       16'd1);
        test_step("PC+1",       16'd2);
        test_step("PC+1",       16'd3);
        
        $display("\n--- Test 2: Branch Taken (BEQ, zero=1) ---");
        branch      = 1;
        branch_type = 0;       // BEQ
        alu_zero    = 1;       // rs == rt
        imm_offset  = 16'd4;   // +4
        // PC was 3, PC+1 = 4, +4 = 8
        test_step("BEQ taken", 16'd8);
        
        branch   = 0;
        alu_zero = 0;
        test_step("Sequential after branch", 16'd9);
        
        $display("\n--- Test 3: Branch Not Taken (BEQ, zero=0) ---");
        branch      = 1;
        branch_type = 0;      // BEQ
        alu_zero    = 0;      // zero flag = 0 → not taken
        imm_offset  = 16'd4;
        // PC was 9 → PC+1 = 10
        test_step("BEQ not taken", 16'd10);
        
        $display("\n--- Test 4: BNE Taken (zero=0) ---");
        branch      = 1;
        branch_type = 1;        // BNE
        alu_zero    = 0;        // rs != rt → take branch
        imm_offset  = 16'hFFFC; // -4
        // PC was 10 → PC+1 = 11 → 11 + (-4) = 7
        test_step("BNE taken (backward)", 16'd7);
        
        $display("\n--- Test 5: BNE Not Taken (zero=1) ---");
        branch      = 1;
        branch_type = 1;     // BNE
        alu_zero    = 1;     // rs == rt → not taken
        imm_offset  = 16'd10;
        // PC was 7 → PC+1 = 8
        test_step("BNE not taken", 16'd8);
        
        $display("\n--- Test 6: Jump (J) ---");
        branch      = 0;
        jump        = 1;
        jump_target = 16'd100;
        test_step("Jump to 100", 16'd100);
        
        jump = 0;
        test_step("Sequential after jump", 16'd101);
        
        $display("\n--- Test 7: Jump and Link (JAL) ---");
        jump        = 1;
        jump_target = 16'd200;
        test_step("JAL to 200", 16'd200);
        // (JAL’s link into R7 is handled outside PC unit)
        
        $display("\n--- Test 8: Jump Register (JR/RET) ---");
        jump      = 0;
        jump_reg  = 1;
        reg_target= 16'd50;
        test_step("JR to 50", 16'd50);
        
        $display("\n--- Test 9: Freeze PC (pc_write = 0) ---");
        jump_reg  = 0;
        pc_write  = 0;       // freeze
        jump      = 1;
        jump_target = 16'd500;
        test_step("PC frozen (should stay at 50)", 16'd50);
        
        pc_write  = 1;
        jump      = 0;
        test_step("PC unfrozen, sequential", 16'd51);
        
        $display("\n--- Test 10: Reset ---");
        reset = 1;
        #20;
        reset = 0;
        test_step("After reset", 16'd0);
        
        $display("\n--- Test 11: PC+1 calculation ---");
        $display("  When PC = %0d, PC+1 = %0d", pc_value, pc_plus_one);
        test_step("Verify PC+1", 16'd1);
        $display("  When PC = %0d, PC+1 = %0d", pc_value, pc_plus_one);
        
        $display("\n==========================================");
        $display("    PC Unit Test Complete");
        $display("==========================================");
        
        #100;
        $finish;
    end

endmodule
