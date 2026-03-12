`timescale 1ns / 1ps

module alu_tb;
    // Testbench signals
    reg [15:0] a, b;
    reg [2:0] alu_control;
    wire [15:0] result;
    wire zero, negative;
    
    // Test variables for tracking
    integer pass_count = 0;
    integer test_count = 0;
    
    // Instantiate ALU Unit Under Test
    alu uut (
        .a(a),
        .b(b), 
        .alu_control(alu_control),
        .result(result),
        .zero(zero),
        .negative(negative)
    );
    
    // Test task to simplify verification
    task check_result;
        input [15:0] expected_result;
        input expected_zero;
        input expected_negative;
        input [100:0] test_name;
        begin
            test_count = test_count + 1;
            #10; // Wait for propagation
            
            if (result === expected_result && 
                zero === expected_zero && 
                negative === expected_negative) begin
                $display("PASS: %s", test_name);
                $display("Result: %d (0x%h), Zero: %b, Negative: %b", 
                         result, result, zero, negative);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: %s", test_name);
                $display("Expected: Result=%d (0x%h), Zero=%b, Negative=%b", 
                         expected_result, expected_result, expected_zero, expected_negative);
                $display("Got: Result=%d (0x%h), Zero=%b, Negative=%b", 
                         result, result, zero, negative);
            end
            $display("");
        end
    endtask
    
    initial begin
        // Initialize VCD dump
        $dumpfile("alu_waveforms.vcd");
        $dumpvars(0, alu_tb);
        
        $display("=== ALU Testbench Started ===");
        $display("");
        
        // Initialize inputs
        a = 16'b0;
        b = 16'b0;
        alu_control = 3'b0;
        
        // Test 1: ADD operation
        $display("--- Testing ADD ---");
        a = 16'd10;
        b = 16'd20;
        alu_control = 3'b000;
        check_result(16'd30, 1'b0, 1'b0, "ADD: 10 + 20 = 30");
        
        // Test 2: SUB operation  
        $display("--- Testing SUB ---");
        a = 16'd50;
        b = 16'd30;
        alu_control = 3'b001;
        check_result(16'd20, 1'b0, 1'b0, "SUB: 50 - 30 = 20");
        
        // Test 3: SUB with negative result
        a = 16'd10;
        b = 16'd20;
        alu_control = 3'b001;
        check_result(-16'd10, 1'b0, 1'b1, "SUB: 10 - 20 = -10 (negative)");
        
        // Test 4: AND operation
        $display("--- Testing AND ---");
        a = 16'h00FF;
        b = 16'h0F0F;
        alu_control = 3'b010;
        check_result(16'h000F, 1'b0, 1'b0, "AND: 0x00FF & 0x0F0F = 0x000F");
        
        // Test 5: OR operation
        $display("--- Testing OR ---");
        a = 16'h00F0;
        b = 16'h000F;
        alu_control = 3'b011;
        check_result(16'h00FF, 1'b0, 1'b0, "OR: 0x00F0 | 0x000F = 0x00FF");
        
        // Test 6: SLT (Set Less Than) - true case
        $display("--- Testing SLT ---");
        a = 16'd5;
        b = 16'd10;
        alu_control = 3'b100;
        check_result(16'd1, 1'b0, 1'b0, "SLT: 5 < 10 = 1 (true)");
        
        // Test 7: SLT - false case
        a = 16'd15;
        b = 16'd10;
        alu_control = 3'b100;
        check_result(16'd0, 1'b1, 1'b0, "SLT: 15 < 10 = 0 (false, zero flag set)");
        
        // Test 8: SLT with negative numbers
        a = 16'hFFFF; // -1
        b = 16'd1;    // +1
        alu_control = 3'b100;
        check_result(16'd1, 1'b0, 1'b0, "SLT: -1 < 1 = 1 (true)");
        
        // Test 9: Zero flag test
        $display("--- Testing Zero Flag ---");
        a = 16'd25;
        b = 16'd25;
        alu_control = 3'b001; // SUB: 25 - 25 = 0
        check_result(16'd0, 1'b1, 1'b0, "Zero flag: 25 - 25 = 0 (zero flag set)");
        
        // Test 10: Negative flag test
        $display("--- Testing Negative Flag ---");
        a = 16'd100;
        b = 16'd200; 
        alu_control = 3'b001; // SUB: 100 - 200 = -100
        check_result(-16'd100, 1'b0, 1'b1, "Negative flag: 100 - 200 = -100 (negative flag set)");
        
        // Test 11: Default case
        $display("--- Testing Default Case ---");
        a = 16'd100;
        b = 16'd200;
        alu_control = 3'b111; // Invalid opcode
        check_result(16'd0, 1'b1, 1'b0, "Default: invalid opcode returns 0");
        
        // Summary
        $display("=== Test Summary ===");
        $display("Tests passed: %0d/%0d", pass_count, test_count);
        if (pass_count == test_count) begin
            $display("*** ALL TESTS PASSED! ***");
        end else begin
            $display("*** SOME TESTS FAILED! ***");
        end
        
        // Finish simulation
        #100;
        $finish;
    end

endmodule