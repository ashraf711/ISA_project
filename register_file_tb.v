`timescale 1ns / 1ps

module register_file_tb;
    // Testbench signals
    reg clk, reset;
    reg [2:0] read_reg1, read_reg2, write_reg;
    reg [15:0] write_data;
    reg reg_write;
    wire [15:0] read_data1, read_data2;
    
    integer i;  // for loops

    // Instantiate Register File
    register_file uut (
        .clk(clk), .reset(reset),
        .read_reg1(read_reg1), .read_reg2(read_reg2),
        .read_data1(read_data1), .read_data2(read_data2),
        .write_reg(write_reg), .write_data(write_data),
        .reg_write(reg_write)
    );
    
    // Clock generation (50 MHz)
    always #10 clk = ~clk;  // 20ns period = 50MHz
    
    initial begin
        // Initialize VCD dump
        $dumpfile("register_file_waveforms.vcd");
        $dumpvars(0, register_file_tb);
        
        $display("=== Register File Testbench ===");
        
        // Initialize
        clk = 0;
        reset = 1;
        read_reg1 = 0;
        read_reg2 = 0;
        write_reg = 0;
        write_data = 0;
        reg_write = 0;
        
        // Apply reset
        #20;
        reset = 0;
        #20;
        
        // 1. Test R0 (hardwired to 0)
        $display("\n1. Testing R0 (hardwired to 0):");
        read_reg1 = 3'b000;
        #10;
        $display("Read R0 = %d (0x%h) - Should be 0", read_data1, read_data1);
        
        // 2. Basic writes and reads
        $display("\n2. Testing write/read operations:");
        
        // Write to R1
        @(posedge clk);
        write_reg  = 3'b001;
        write_data = 16'h1234;
        reg_write  = 1;
        @(posedge clk);
        reg_write = 0;
        #5;
        $display("Wrote: R1 = 0x%h", write_data);
        
        // Read from R1
        read_reg1 = 3'b001;
        #10;
        $display("Read R1 = 0x%h - Should match write", read_data1);
        
        // Write to R2
        @(posedge clk);
        write_reg  = 3'b010;
        write_data = 16'h5678;
        reg_write  = 1;
        @(posedge clk);
        reg_write = 0;
        #5;
        $display("Wrote: R2 = 0x%h", write_data);
        
        // Test simultaneous read of R1 and R2
        read_reg1 = 3'b001;
        read_reg2 = 3'b010;
        #10;
        $display("Simultaneous read: R1=0x%h, R2=0x%h", read_data1, read_data2);
        
        // 3. Test that R0 cannot be written
        $display("\n3. Testing R0 write protection:");
        @(posedge clk);
        write_reg  = 3'b000;  // Try to write to R0
        write_data = 16'hFFFF;
        reg_write  = 1;
        @(posedge clk);
        reg_write = 0;
        #5;
        $display("Attempted to write 0xFFFF to R0");
        // Explicitly read R0 now
        read_reg1 = 3'b000;
        #10;
        $display("Read R0 = 0x%h - Should still be 0", read_data1);
        
        // 4. Test reading while writing (write-first behavior)
        $display("\n4. Testing read-during-write behavior (write-first):");
        
        // Setup initial value for R3
        @(posedge clk);
        write_reg  = 3'b011;
        write_data = 16'h1111;
        reg_write  = 1;
        @(posedge clk);
        reg_write = 0;
        #20;
        
        // Read before write
        read_reg1 = 3'b011;
        #5;
        $display("Before write: R3 = 0x%h (expected 0x1111)", read_data1);
        
        // Now write new value while reading
        @(posedge clk);
        write_reg  = 3'b011;
        write_data = 16'h2222;
        reg_write  = 1;
        // After this posedge, register is updated (write-first),
        // so reads will see NEW value 0x2222.
        @(posedge clk);
        reg_write = 0;
        #5;
        $display("After write cycle: R3 = 0x%h (expected new value 0x2222)", read_data1);
        
        // 5. Test all registers
        $display("\n5. Testing all registers:");
        for (i = 1; i < 8; i = i + 1) begin  // Skip R0
            @(posedge clk);
            write_reg  = i[2:0];
            write_data = 16'h1000 + i;  // Different value for each register
            reg_write  = 1;
            @(posedge clk);
            reg_write = 0;
            #10;
            
            read_reg1 = i[2:0];
            #5;
            if (read_data1 == write_data) begin
                $display("R%d: PASS - wrote 0x%h, read 0x%h", i, write_data, read_data1);
            end else begin
                $display("R%d: FAIL - wrote 0x%h, read 0x%h", i, write_data, read_data1);
            end
        end
        
        $display("\n=== All tests completed ===");
        #100;
        $finish;
    end

endmodule
