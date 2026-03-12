`timescale 1ns / 1ps

module register_file(
    input wire        clk,           // Clock
    input wire        reset,         // Reset 
    
    // Read ports
    input wire [2:0]  read_reg1,     // rs field
    input wire [2:0]  read_reg2,     // rt field
    output reg [15:0] read_data1,    // Data from rs
    output reg [15:0] read_data2,    // Data from rt
    
    // Write port
    input wire [2:0]  write_reg,     // rd or rt field
    input wire [15:0] write_data,    // Data to write
    input wire        reg_write      // Write enable
);

    // 8 registers × 16-bit
    reg [15:0] registers [0:7];
    
    // Initialize registers 
    integer i;
    initial begin
        for (i = 0; i < 8; i = i + 1) begin
            registers[i] = 16'b0;
        end
    end
    
    // Reset logic 
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 8; i = i + 1) begin
                registers[i] <= 16'b0;
            end
        end
    end
    
    // Read ports - COMBINATIONAL 
    always @(*) begin
        // Read port 1
        if (read_reg1 == 3'b000) begin
            read_data1 = 16'b0;  // R0 is hardwired to 0
        end else begin
            read_data1 = registers[read_reg1];
        end
        
        // Read port 2  
        if (read_reg2 == 3'b000) begin
            read_data2 = 16'b0;  // R0 is hardwired to 0
        end else begin
            read_data2 = registers[read_reg2];
        end
    end
    
    // Write port - SYNCHRONOUS (on clock edge)
    always @(posedge clk) begin
        if (reg_write && write_reg != 3'b000) begin  
            registers[write_reg] <= write_data;
        end
    end

endmodule