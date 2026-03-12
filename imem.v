`timescale 1ns / 1ps

module imem (
    input  wire [9:0]  address,      // 10-bit PC address (0 - 1023)
    output wire [15:0] instruction   // 16-bit instruction output
);

    // 1024 x 16-bit instruction memory
    reg [15:0] memory [0:1023];

    integer i;

    // Asynchronous read
    assign instruction = memory[address];

    // Initialize memory contents
    initial begin
        $display("[IMEM] Initializing instruction memory...");

        // Fill with safe NOP: ADD r0, r0, r0 
        // Encoding: opcode=0000, rd=0, rs=0, rt=0, funct=000
        for (i = 0; i < 1024; i = i + 1) begin
            memory[i] = 16'b0000_000_000_000_000;
        end

        // Load program from external hex file
        $display("[IMEM] Loading program from program.hex ...");
        $readmemh("program.hex", memory);
        $display("[IMEM] Program load complete.");
    end

endmodule
