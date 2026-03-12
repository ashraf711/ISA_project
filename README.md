# 16-bit RISC ISA and Single-Cycle CPU in Verilog

This project implements a **16-bit RISC-style Instruction Set Architecture (ISA)** and a **single-cycle CPU** using **Verilog HDL**. The goal of the project is to design a minimal but functional processor that supports arithmetic operations, memory access, control flow, and basic program execution.

The processor includes core components typically found in a CPU datapath such as a **Program Counter (PC)**, **Instruction Memory**, **Data Memory**, **Register File**, **Arithmetic Logic Unit (ALU)**, **Control Unit**, and **Sign Extension Unit**. These modules work together to fetch, decode, and execute instructions in a single clock cycle.

The implemented ISA supports multiple types of instructions including arithmetic and logical operations, memory load/store instructions, branch instructions, and jump instructions. The architecture uses **16-bit instructions and registers**, making it compact while still demonstrating key processor design concepts.

Programs are loaded into memory using a **hexadecimal instruction file**, and the CPU executes them sequentially while updating registers and memory as required by each instruction.

This project was developed as part of a **Computer Architecture / ISA design course** to demonstrate understanding of processor architecture, datapath design, control logic, and hardware description using Verilog.

## Report

A detailed explanation of the architecture, instruction set, design decisions, and implementation is provided in the project report: isa_final_report.pdf


The report includes:
- ISA design and instruction formats
- CPU datapath architecture
- Module descriptions
- Implementation details
- Testing and verification

## Author

Md Ashraf Hossain Ifty
