`timescale 1ns / 1ps

module imem_tb;
    // Testbench signals
    reg [9:0] address;
    wire [15:0] instruction;
    
    // Instantiate the Instruction Memory
    imem uut (
        .address(address),
        .instruction(instruction)
    );
    
    initial begin
        // Initialize VCD
        $dumpfile("imem_waveforms.vcd");
        $dumpvars(0, imem_tb);
        
        $display("==========================================");
        $display("    Instruction Memory Testbench");
        $display("==========================================");
        
        // Test 1: Read the loaded program sequentially
        $display("\n--- Test 1: Sequential Read of Program ---");
        for (address = 0; address < 10; address = address + 1) begin
            #10; // Small delay for each read
            $display("  PC=%3d: instruction = 0x%04h", address, instruction);
        end
        
        // Test 2: Random access reads
        $display("\n--- Test 2: Random Access Reads ---");
        address = 10'd0;   #10; $display("  PC=%3d: 0x%04h", address, instruction);
        address = 10'd2;   #10; $display("  PC=%3d: 0x%04h", address, instruction);
        address = 10'd5;   #10; $display("  PC=%3d: 0x%04h", address, instruction);
        address = 10'd3;   #10; $display("  PC=%3d: 0x%04h", address, instruction);
        
        // Test 3: Verify unused memory is NOP (0x0000)
        $display("\n--- Test 3: Unused Memory Check (should be NOP = 0x0000) ---");
        address = 10'd100; #10; 
        $display("  PC=%3d: 0x%04h %s", address, instruction, 
                (instruction == 16'h0000) ? "✓" : "✗ ERROR!");
        
        address = 10'd500; #10;
        $display("  PC=%3d: 0x%04h %s", address, instruction,
                (instruction == 16'h0000) ? "✓" : "✗ ERROR!");
        
        address = 10'd999; #10; 
        $display("  PC=%3d: 0x%04h %s", address, instruction,
                (instruction == 16'h0000) ? "✓" : "✗ ERROR!");
        
        // Test 4: Edge cases
        $display("\n--- Test 4: Edge Cases ---");
        address = 10'b1111111111; // Address 1023 (max)
        #10;
        $display("  Max address (1023): 0x%04h", instruction);
        
        address = 10'b0000000000; // Back to 0
        #10;
        $display("  Back to address 0: 0x%04h", instruction);
        
        $display("\n==========================================");
        $display("    IMEM Test Complete");
        $display("==========================================");
        
        #100;
        $finish;
    end
    


endmodule