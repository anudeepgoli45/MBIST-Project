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

The MBIST architecture consists of eight main functional blocks connected through the top module `mbist_top`. These blocks work together to perform automatic SRAM testing using the March mSR+ algorithm.

### Major Components

1. **BIST Controller (`bist_ctrl`):** Controls the overall testing sequence using a four-state FSM (IDLE, ISSUE, CHECK and ADV).

2. **Pattern Generator (`pattern_gen`):** Generates the required read/write operations and test data (0x00 or 0xFF) according to the March mSR+ algorithm.

3. **Address Generator (`addr_gen`):** Generates 4-bit memory addresses from 0 to 15 in ascending or descending order depending on the test operation.

4. **Data Comparator (`data_comp`):** Compares the actual data read from SRAM with the expected data to identify memory faults.

5. **Fault Logger (`fault_logger`):** Records the first failure address and failure step, and counts the total number of detected mismatches.

6. **Status Monitor (`status_monitor`):** Monitors the testing process, indicates test completion and counts the busy clock cycles.

7. **Pass/Fail Indicator (`pass_fail_ind`):** Generates the test completion, pass and fail signals based on the test results.

8. **Test Mode Controller (`test_mode_ctrl`):** Selects between normal functional memory operation and MBIST testing operation.

### Memory and Fault Injection

- **SRAM Memory:** A 16 × 8 SRAM model is connected externally to the MBIST top module for memory read and write operations.
- **Fault Injection Model:** Introduces different memory faults during simulation to verify the fault detection capability of the MBIST design.

### MBIST Architecture Block Diagram

![MBIST Architecture](mbist_architecture.png)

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
