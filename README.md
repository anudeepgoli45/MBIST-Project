# SRAM Memory Built-In Self-Test (MBIST) Using Verilog

**Design and Implementation of an SRAM Memory Built-In Self-Test Architecture Using the March mSR+ Algorithm**

---

## 1. Project Overview

Memory Built-In Self-Test (MBIST) is a technique used to test memory circuits automatically without requiring external testing equipment.

This project implements an SRAM Memory Built-In Self-Test architecture using Verilog HDL based on the March mSR+ algorithm.

The design tests a 16 × 8 SRAM memory and identifies different types of memory faults through automatic read and write operations, fault injection and data comparison.

The project covers RTL design, simulation, synthesis and physical layout implementation.

## 2. Project Objectives

- To design an MBIST architecture using Verilog HDL.
- To implement the March mSR+ memory test algorithm.
- To perform automatic testing of a 16 × 8 SRAM.
- To generate test patterns and memory addresses.
- To introduce different memory faults using a fault-injection model.
- To detect faults by comparing expected and actual memory data.
- To verify the design through simulation.
- To perform synthesis and physical layout implementation.

## 3. Project Architecture

The MBIST architecture consists of eight main functional blocks connected through the top module `mbist_top`.

These blocks work together to perform automatic SRAM testing using the March mSR+ algorithm.

### Major Components

1. **BIST Controller (`bist_ctrl`):** Controls the overall testing sequence using a four-state FSM (IDLE, ISSUE, CHECK and ADV).

2. **Pattern Generator (`pattern_gen`):** Generates the required read/write operations and test data (0x00 or 0xFF) according to the March mSR+ algorithm.

3. **Address Generator (`addr_gen`):** Generates 4-bit memory addresses from 0 to 15 in ascending or descending order depending on the test operation.

4. **Data Comparator (`data_comp`):** Compares the actual data read from SRAM with the expected data to identify memory faults.

5. **Fault Logger (`fault_logger`):** Records the first failure address and failure step, and counts the total number of detected mismatches.

6. **Status Monitor (`status_monitor`):** Monitors the testing process, indicates test completion and counts the busy clock cycles.

7. **Pass/Fail Indicator (`pass_fail_ind`):** Generates the test completion, pass and fail signals based on the test results.

8. **Test Mode Controller (`test_mode_ctrl`):** Selects between normal functional memory operation and MBIST testing operation.

### SRAM Memory

A 16 × 8 SRAM memory model is connected externally to the MBIST top module through memory control and data signals.

### Fault Injection Model

The fault-injection SRAM model introduces different memory faults during simulation to verify the fault-detection capability of the MBIST design.

### MBIST Functional Block Diagram

![MBIST Architecture](mbist_architecture.png)

## 4. Memory Fault Models

The project implements six memory fault models:

1. **Stuck-at-0 (SAF0):** A memory bit always returns 0.
2. **Stuck-at-1 (SAF1):** A memory bit always returns 1.
3. **Transition Fault (0 to 1):** A memory bit cannot change from 0 to 1.
4. **Transition Fault (1 to 0):** A memory bit cannot change from 1 to 0.
5. **Deceptive Read Destructive Fault (DRDF):** A read operation returns the correct value but changes the stored bit, affecting subsequent reads.
6. **Inversion Coupling Fault (CFin):** A change in one memory cell causes another memory cell to invert.

These faults are introduced using the fault-injection SRAM model to verify the MBIST fault-detection mechanism.

## 5. Technologies and Tools Used

### Hardware Description and Design

- Verilog HDL
- SRAM Memory Modelling
- Finite State Machines (FSM)
- March mSR+ Memory Test Algorithm
- Digital Logic Design

### EDA Tools

- **Xilinx Vivado:** RTL simulation and synthesis.
- **Cadence Genus:** Logic synthesis.
- **Cadence Innovus:** Physical design and layout implementation.

## 6. Project Files

| File Name | Description |
|---|---|
| `sram.v` | Main Verilog source containing MBIST modules, SRAM and fault-injection model |
| `sram_tb.v` | Testbench for simulation and verification |
| `mbist_architecture.png` | Functional MBIST block diagram |
| `mbist_top_layout.png` | Physical layout of the MBIST design |
| `mbist_top_layout.gif` | Physical layout visualization |
| `MBIST_March_mSR_Plus_Project_Report.pdf` | Complete project documentation |

## 7. Working Principle

The MBIST operation follows these steps:

1. The BIST controller receives the test start signal.
2. The pattern generator generates the required March mSR+ test operations.
3. The address generator provides ascending or descending memory addresses.
4. The controller performs the required read and write operations on SRAM.
5. The comparator checks the actual memory output against the expected data.
6. If a mismatch occurs, the fault logger records the failure address and test step.
7. The status monitor tracks the testing process and indicates completion.
8. The pass/fail indicator provides the final test result.

## 8. Physical Design and Layout

After RTL design and synthesis, the MBIST design was taken through physical design using Cadence Innovus.

The following image shows the physical layout of the MBIST design, including the placement of circuit components, routing layers and interconnections.

### Physical Layout Diagram

![MBIST Physical Layout](mbist_top_layout.png)

### Layout Visualization

![MBIST Layout Visualization](mbist_top_layout.gif)

## 9. Simulation and Implementation Results

The design was verified using Verilog simulation.

### Simulation Results

- The fault-free SRAM memory passed the MBIST test.
- All six injected fault types were detected in the tested fault scenarios.
- The first failure address and failure step were recorded.
- The total number of detected mismatches was counted.
- The complete March mSR+ test was performed in 896 clock cycles.

### Synthesis Results

- RTL synthesis was performed using Xilinx Vivado.
- Logic synthesis was performed using Cadence Genus.
- The synthesised design contained 284 cells.
- Reported area: 571.824 library units.
- Reported power: 63.36 µW.
- Positive timing slack: 193 ps at a 2000 ps clock constraint.

### Physical Design Results

- Physical layout was completed using Cadence Innovus.
- The design completed physical layout implementation without DRC violations.

**Note:** The fault-detection results correspond to the six injected fault cases tested in this project. They do not represent complete memory fault coverage.

## 10. Conclusion

This project demonstrates the design and implementation of a Memory Built-In Self-Test architecture for SRAM using Verilog HDL and the March mSR+ algorithm.

The design integrates an FSM-based BIST controller, pattern generator, address generator, data comparator and other supporting modules to perform automatic memory testing.

Simulation results demonstrate the detection of six injected memory fault types. The design was also synthesised and taken through physical layout implementation.

The project provides practical understanding of memory testing, fault modelling, RTL design, synthesis and VLSI physical design.

## 11. Project Report

The complete project report contains detailed information about the architecture, methodology, Verilog implementation, simulation results, synthesis results and physical design.

### Complete Project Documentation

[View MBIST Project Report (PDF)](MBIST_March_mSR_Plus_Project_Report.pdf)

---

## Project Information

**Project Title:** SRAM Memory Built-In Self-Test (MBIST)

**Algorithm:** March mSR+

**Hardware Description Language:** Verilog HDL

**Memory Size:** 16 × 8 SRAM

**Simulation and Synthesis:** Xilinx Vivado

**Logic Synthesis:** Cadence Genus

**Physical Design:** Cadence Innovus
