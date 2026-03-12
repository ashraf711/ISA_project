`timescale 1ns / 1ps

module sign_extend_tb;
    // Testbench signals
    reg [5:0] imm6;
    reg [11:0] addr12;
    reg imm_type; // 0 = sign-extend, 1 = zero-extend
    reg is_j_type;
    wire [15:0] extended_out;
    
    // Instantiate Sign Extension Unit
    sign_extend uut (
        .imm6(imm6),
        .addr12(addr12),
        .imm_type(imm_type),
        .is_j_type(is_j_type),
        .extended_out(extended_out)
    );
    
    // Test task
    task test_imm6;
        input [5:0] test_imm;
        input test_type;
        input [15:0] expected;
        input [100:0] test_name;
        begin
            imm6 = test_imm;
            addr12 = 12'b0;
            imm_type = test_type;
            is_j_type = 0;
            #10;
            if (extended_out === expected) begin
                $display("Correct %s: imm6=%6b -> 0x%04h", test_name, test_imm, extended_out);
            end else begin
                $display("Incorrect %s: imm6=%6b -> 0x%04h (expected 0x%04h)", 
                        test_name, test_imm, extended_out, expected);
            end
        end
    endtask
    
    task test_addr12;
        input [11:0] test_addr;
        input [15:0] expected;
        input [100:0] test_name;
        begin
            imm6 = 6'b0;
            addr12 = test_addr;
            imm_type = 0; // Don't care for J-type
            is_j_type = 1;
            #10;
            if (extended_out === expected) begin
                $display("Correct %s: addr12=%12b -> 0x%04h", test_name, test_addr, extended_out);
            end else begin
                $display("Incorrect %s: addr12=%12b -> 0x%04h (expected 0x%04h)", 
                        test_name, test_addr, extended_out, expected);
            end
        end
    endtask
    
    initial begin
        // Initialize VCD
        $dumpfile("sign_extend_waveforms.vcd");
        $dumpvars(0, sign_extend_tb);
        
        $display("==========================================");
        $display("    Sign Extension Unit Testbench");
        $display("==========================================");
        
        // Initialize
        imm6 = 0;
        addr12 = 0;
        imm_type = 0;
        is_j_type = 0;
        
        #10;
        
        $display("\n--- Test 1: Sign Extension (for ADDI, LW, SW, BEQ, BNE) ---");
        $display("   (Copy MSB to fill upper bits)");
        
        // Positive numbers (MSB = 0)
        test_imm6(6'b000101, 1'b0, 16'h0005, "Positive +5");
        test_imm6(6'b001010, 1'b0, 16'h000A, "Positive +10");
        test_imm6(6'b011111, 1'b0, 16'h001F, "Positive +31 (max positive)");
        
        // Negative numbers (MSB = 1)
        test_imm6(6'b111111, 1'b0, 16'hFFFF, "Negative -1");
        test_imm6(6'b111011, 1'b0, 16'hFFFB, "Negative -5");
        test_imm6(6'b100000, 1'b0, 16'hFFE0, "Negative -32 (min negative)");
        
        // Edge cases
        test_imm6(6'b100001, 1'b0, 16'hFFE1, "Negative -31");
        test_imm6(6'b000000, 1'b0, 16'h0000, "Zero");
        
        $display("\n--- Test 2: Zero Extension (for ORI) ---");
        $display("   (Fill upper bits with 0)");
        
        test_imm6(6'b000101, 1'b1, 16'h0005, "5 zero-extended");
        test_imm6(6'b001010, 1'b1, 16'h000A, "10 zero-extended");
        test_imm6(6'b011111, 1'b1, 16'h001F, "31 zero-extended");
        test_imm6(6'b111111, 1'b1, 16'h003F, "63 zero-extended (max)");
        test_imm6(6'b100000, 1'b1, 16'h0020, "32 zero-extended");
        
        $display("\n--- Test 3: J-type Address Extension (for J, JAL, LUI) ---");
        $display("   (Zero-extend 12-bit address to 16-bit)");
        
        // Small addresses
        test_addr12(12'h000, 16'h0000, "Address 0x000");
        test_addr12(12'h001, 16'h0001, "Address 0x001");
        test_addr12(12'h00A, 16'h000A, "Address 0x00A");
        
        // Medium addresses
        test_addr12(12'h100, 16'h0100, "Address 0x100");
        test_addr12(12'h555, 16'h0555, "Address 0x555");
        
        // Large addresses (near max for 1024-word memory)
        test_addr12(12'h3FF, 16'h03FF, "Address 0x3FF (1023 dec)");
        
        // Max 12-bit address
        test_addr12(12'hFFF, 16'h0FFF, "Address 0xFFF (max 12-bit)");
        
        $display("\n--- Test 4: Instruction Type Scenarios ---");
        
        // ADDI (I-type, sign-extend)
        $display("  ADDI scenario:");
        imm6 = 6'b111011; // -5
        addr12 = 12'h000;
        imm_type = 0; // Sign-extend
        is_j_type = 0; // I-type
        #10;
        $display("    ADDI with -5: 0x%04h (should be 0xFFFB)", extended_out);
        
        // ORI (I-type, zero-extend)
        $display("  ORI scenario:");
        imm6 = 6'b111011; // 59 in unsigned
        imm_type = 1; // Zero-extend
        is_j_type = 0;
        #10;
        $display("    ORI with 59: 0x%04h (should be 0x003B)", extended_out);
        
        // J (J-type, zero-extend addr12)
        $display("  J scenario:");
        addr12 = 12'h155; // Jump to address 0x155
        imm_type = 0; // Don't care
        is_j_type = 1;
        #10;
        $display("    J to 0x155: 0x%04h (should be 0x0155)", extended_out);
        
        // LUI (J-type, special handling - but extension is same)
        $display("  LUI scenario:");
        addr12 = 12'h2A4; // Upper bits for constant
        is_j_type = 1;
        #10;
        $display("    LUI with 0x2A4: 0x%04h (should be 0x02A4)", extended_out);
        
        $display("\n--- Test 5: Verification Table ---");
        $display("  imm6   type  |  hex result");
        $display("  -------------|------------");
        
        imm_type = 0; // Sign-extend
        imm6 = 6'b000101; #10; $display("  000101  sign | 0x%04h", extended_out);
        imm6 = 6'b111011; #10; $display("  111011  sign | 0x%04h", extended_out);
        
        imm_type = 1; // Zero-extend
        imm6 = 6'b000101; #10; $display("  000101  zero | 0x%04h", extended_out);
        imm6 = 6'b111011; #10; $display("  111011  zero | 0x%04h", extended_out);
        
        is_j_type = 1; // J-type
        addr12 = 12'h123; #10; $display("  0x123   J    | 0x%04h", extended_out);
        
        $display("\n==========================================");
        $display("    Sign Extension Test Complete");
        $display("==========================================");
        
        #100;
        $finish;
    end

endmodule