`timescale 1ns / 1ps

module dmem_tb;
    // Testbench signals
    reg        clk;
    reg [9:0]  address;
    reg [15:0] write_data;
    reg        mem_write;
    wire [15:0] read_data;
    
    // Instantiate Data Memory
    dmem uut (
        .clk(clk),
        .address(address),
        .write_data(write_data),
        .mem_write(mem_write),
        .read_data(read_data)
    );
    
    // Clock generation (50 MHz)
    always #10 clk = ~clk;  // 20 ns period
    
    initial begin
        // Initialize VCD dump
        $dumpfile("dmem_waveforms.vcd");
        $dumpvars(0, dmem_tb);
        
        $display("==========================================");
        $display("    Data Memory Testbench");
        $display("==========================================");
        
        // Initialize
        clk        = 0;
        address    = 0;
        write_data = 0;
        mem_write  = 0;
        
        #20; 
        
        // Test 1: Read initial values 
        $display("\n--- Test 1: Read Initial Values ---");
        
        address = 0;   #10; $display("  Read address %3d: %5d (0x%04h)", address, read_data, read_data);
        address = 1;   #10; $display("  Read address %3d: %5d (0x%04h)", address, read_data, read_data);
        address = 10;  #10; $display("  Read address %3d: %5d (0x%04h)", address, read_data, read_data);
        address = 11;  #10; $display("  Read address %3d: %5d (0x%04h)", address, read_data, read_data);
        
        // Test 2: Write operations
        $display("\n--- Test 2: Write Operations ---");
        
        // Write to address 2
        @(posedge clk);
        address    <= 10'd2;
        write_data <= 16'h1234;
        mem_write  <= 1;
        @(posedge clk);
        mem_write  <= 0;
        @(negedge clk);
        $display("  Wrote: memory[2] = 0x%04h", 16'h1234);
        
        // Write to address 3
        @(posedge clk);
        address    <= 10'd3;
        write_data <= 16'hABCD;
        mem_write  <= 1;
        @(posedge clk);
        mem_write  <= 0;
        @(negedge clk);
        $display("  Wrote: memory[3] = 0x%04h", 16'hABCD);
        
        // Write to address 100
        @(posedge clk);
        address    <= 10'd100;
        write_data <= 16'h5555;
        mem_write  <= 1;
        @(posedge clk);
        mem_write  <= 0;
        @(negedge clk);
        $display("  Wrote: memory[100] = 0x%04h", 16'h5555);
        
        // Test 3: Verify writes by reading back
        $display("\n--- Test 3: Read After Write ---");
        
        address = 10'd2;   #10; $display("  Read address %3d: 0x%04h %s", address, read_data, 
                                         (read_data == 16'h1234) ? "✓" : "✗");
        address = 10'd3;   #10; $display("  Read address %3d: 0x%04h %s", address, read_data,
                                         (read_data == 16'hABCD) ? "✓" : "✗");
        address = 10'd100; #10; $display("  Read address %3d: 0x%04h %s", address, read_data,
                                         (read_data == 16'h5555) ? "✓" : "✗");
        
        // Test 4: Read-Modify-Write sequence
        $display("\n--- Test 4: Read-Modify-Write Sequence ---");
        
        // Read existing value at address 1
        address = 10'd1;
        #10;
        $display("  Current value at address 1: %0d (0x%04h)", read_data, read_data);
        
        // Compute new value and write back
        
        @(posedge clk);
        write_data <= read_data + 1;
        mem_write  <= 1;
        @(posedge clk);
        mem_write  <= 0;
        @(negedge clk);
        $display("  Wrote new value (addr 1): %0d (0x%04h)", write_data, write_data);
        
        // Read back to verify
        address = 10'd1;
        #10;
        $display("  Read back addr 1: %0d (0x%04h)", read_data, read_data);
        
        // Test 5: Concurrent Read/Write (same address)
        $display("\n--- Test 5: Concurrent Read/Write @ address 50 ---");
        
        address = 10'd50;
        #10;
        $display("  Before write: read_data = 0x%04h", read_data);
        
        // Write at next clock edge
        @(posedge clk);
        write_data <= 16'h9999;
        mem_write  <= 1;
        
        @(posedge clk);
        mem_write  <= 0;
        #10;
        $display("  After write: read_data = 0x%04h %s", 
                 read_data, (read_data == 16'h9999) ? "✓" : "✗");
        
        // Test 6: Edge cases
        $display("\n--- Test 6: Edge Cases ---");
        
        // Max address (1023)
        address = 10'd1023;
        #10;
        $display("  Max address (1023): 0x%04h (initially 0)", read_data);
        
        // Overwrite address 0
        @(posedge clk);
        address    <= 10'd0;
        write_data <= 16'h7777;
        mem_write  <= 1;
        @(posedge clk);
        mem_write  <= 0;
        #10;
        $display("  Overwrite address 0: 0x%04h %s", read_data, 
                 (read_data == 16'h7777) ? "✓" : "✗");
        
        $display("\n==========================================");
        $display("    DMEM Test Complete");
        $display("==========================================");
        
        #100;
        $finish;
    end

endmodule
