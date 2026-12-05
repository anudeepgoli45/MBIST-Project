# Memory Built-In Self-Test (MBIST) Using Verilog

## 1. Project Overview

Memory Built-In Self-Test (MBIST) is a technique used to test memory circuits automatically without requiring external testing equipment.

This project implements an MBIST architecture using Verilog HDL to test an SRAM memory and identify different types of memory faults.

The design includes a BIST controller, pattern generator, SRAM memory model, fault injection mechanism, and test result checking.

## 2. Objectives

- To design an MBIST architecture using Verilog HDL.
- To perform automatic SRAM testing.
- To generate test patterns for memory testing.
- To inject different types of faults into the memory.
- To detect faults by comparing expected and actual memory data.
- To verify the functionality through simulation.

## 3. Project Architecture

The major components of the project are:

1. **BIST Controller:** Controls the overall testing sequence using different FSM states.
2. **Pattern Generator:** Generates memory test patterns based on the March mSR+ algorithm.
3. **SRAM Memory:** A 16 × 8 memory model used for storing and retrieving data.
4. **Fault Injection Module:** Introduces different memory faults to verify the testing mechanism.
5. **Test Mode Controller:** Selects between normal functional operation and BIST operation.
6. **Comparator:** Compares expected data with the actual memory output to identify errors.
7. ### MBIST Block Diagram

![MBIST Architecture](<img width="765" height="494" alt="architecture_mbist" src="https://github.com/user-attachments/assets/e4194000-6875-40c9-b52a-3c7651137de4" />
)

## 4. Fault Models

The project supports the following fault models:

- Stuck-at-0 Fault
- Stuck-at-1 Fault
- Transition Fault (0 to 1)
- Transition Fault (1 to 0)
- Deceptive Read Destructive Fault (DRDF)
- Coupling Fault (CFin)

## 5. Technologies Used

- Verilog HDL
- SRAM Memory Modelling
- Finite State Machines (FSM)
- March Memory Test Algorithm
- Digital Logic Design
- Simulation and Verification

## 6. Files Included

| File | Description |
|---|---|
| sram.v | Main Verilog design containing SRAM, fault injection, and MBIST-related modules |
| sram_tb.v | Testbench used for simulation and verification |
| mbist_top_layout.png | MBIST design layout |
| mbist_top_layout.gif | MBIST layout visualization |

## 7. Working Principle

1. The BIST controller receives the test start signal.
2. The pattern generator generates the required test patterns.
3. The controller performs read and write operations on SRAM.
4. Faults can be injected into the memory to simulate faulty conditions.
5. The comparator checks the actual memory output against the expected data.
6. The test sequence continues until all required operations are completed.

## 8. Physical Layout Diagram

![MBIST Architecture](mbist_top_layout.png)

## 9. Conclusion

This project demonstrates the implementation of Memory Built-In Self-Test using Verilog HDL. It provides an approach for automatically testing SRAM memory and identifying different fault conditions using memory test patterns.

The project helps understand memory testing, fault modelling, FSM-based control, and digital design verification.

## 10. Project Report

The complete project documentation is available below:

[View MBIST Project Report (PDF)](MBIST_March_mSR_Plus_Project_Report.pdf)
