`timescale 1ns / 1ps

// 16-bit Data Memory (DMEM)
// - 1024 x 16-bit words
// - Asynchronous read
// - Synchronous write (on rising edge)

module dmem (
    input  wire        clk,          // Clock for synchronous writes
    input  wire [9:0]  address,      // 10-bit word address (0–1023)
    input  wire [15:0] write_data,   // Data to write (from register file, SW)
    input  wire        mem_write,    // Write enable (1 = store on this cycle)
    output wire [15:0] read_data     // Data read from memory (for LW)
);

    // 1024 × 16-bit data memory
    reg [15:0] memory [0:1023];

    integer i;

    
    assign read_data = memory[address];

    
    initial begin
        $display("[DMEM] Initializing data memory...");

        // Initialize all memory locations to 0
        for (i = 0; i < 1024; i = i + 1) begin
            memory[i] = 16'h0000;
        end
    end

    // Synchronous write: occurs on rising clock edge when mem_write = 1
    always @(posedge clk) begin
        if (mem_write) begin
            memory[address] <= write_data;

        end
    end

endmodule
