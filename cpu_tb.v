`timescale 1ns / 1ps

module cpu_tb;

    // Clock & reset
    reg clk;
    reg reset;

    // Debug outputs from CPU
    wire [15:0] pc;
    wire [15:0] instr;

    // Instantiate the CPU
    cpu uut (
        .clk   (clk),
        .reset (reset),
        .pc    (pc),
        .instr (instr)
    );

    // Clock generation: 20ns period -> 50 MHz
    always #10 clk = ~clk;

    integer cycle;

    initial begin
        // VCD 
        $dumpfile("cpu_waveforms.vcd");
        $dumpvars(0, cpu_tb);

        $display("===============================================");
        $display("           CPU Top-Level Testbench");
        $display("===============================================");

        // Init
        clk   = 1'b0;
        reset = 1'b1;

        // Hold reset for a few cycles
        #50;
        reset = 1'b0;
        $display("Reset deasserted, starting execution...\n");

       
        cycle = 0;
        fork : RUN_BLOCK
            begin
                for (cycle = 0; cycle < 200; cycle = cycle + 1) begin
                    @(posedge clk);
                    #1; // allow signals to settle for display

                    $display("Cycle %3d | PC = %4d (0x%04h) | instr = 0x%04h",
                             cycle, pc, pc, instr);

                    // Check HALT via control unit
                    if (uut.ctrl_inst.halt) begin
                        $display("\n*** HALT detected at cycle %0d, PC = 0x%04h ***\n",
                                 cycle, pc);
                        disable RUN_BLOCK; // exit the forked block
                    end
                end

                $display("\n*** Reached max cycles without HALT ***\n");
            end
        join

        // After HALT or timeout, dump register file and DMEM contents
        $display("===============================================");
        $display("         Final Register File State");
        $display("===============================================");

        // Access internal register file array via hierarchy:
        // uut.rf_inst.registers[0:7]
        $display("Register |   Hex    |   Dec");
        $display("--------------------------------");
        $display("R0       | 0x%04h | %6d", uut.rf_inst.registers[0], uut.rf_inst.registers[0]);
        $display("R1       | 0x%04h | %6d", uut.rf_inst.registers[1], uut.rf_inst.registers[1]);
        $display("R2       | 0x%04h | %6d", uut.rf_inst.registers[2], uut.rf_inst.registers[2]);
        $display("R3       | 0x%04h | %6d", uut.rf_inst.registers[3], uut.rf_inst.registers[3]);
        $display("R4       | 0x%04h | %6d", uut.rf_inst.registers[4], uut.rf_inst.registers[4]);
        $display("R5 (LUI) | 0x%04h | %6d", uut.rf_inst.registers[5], uut.rf_inst.registers[5]);
        $display("R6 (SP)  | 0x%04h | %6d", uut.rf_inst.registers[6], uut.rf_inst.registers[6]);
        $display("R7 (RA)  | 0x%04h | %6d", uut.rf_inst.registers[7], uut.rf_inst.registers[7]);

        $display("\n===============================================");
        $display("           Final DMEM State (0..7)");
        $display("===============================================");
        $display("Addr |   Hex    |   Dec");
        $display("-------------------------");
        $display("  0  | 0x%04h | %6d", uut.dmem_inst.memory[0], uut.dmem_inst.memory[0]);
        $display("  1  | 0x%04h | %6d", uut.dmem_inst.memory[1], uut.dmem_inst.memory[1]);
        $display("  2  | 0x%04h | %6d", uut.dmem_inst.memory[2], uut.dmem_inst.memory[2]);
        $display("  3  | 0x%04h | %6d", uut.dmem_inst.memory[3], uut.dmem_inst.memory[3]);
        $display("  4  | 0x%04h | %6d", uut.dmem_inst.memory[4], uut.dmem_inst.memory[4]);
        $display("  5  | 0x%04h | %6d", uut.dmem_inst.memory[5], uut.dmem_inst.memory[5]);
        $display("  6  | 0x%04h | %6d", uut.dmem_inst.memory[6], uut.dmem_inst.memory[6]);
        $display("  7  | 0x%04h | %6d", uut.dmem_inst.memory[7], uut.dmem_inst.memory[7]);

        $display("\n===============================================");
        $display("            CPU Testbench Finished");
        $display("===============================================");

        #100;
        $finish;
    end

endmodule
