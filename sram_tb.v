`timescale 1ns / 1ps

`timescale 1ns/1ps
module tb_mbist;

    // 0 = run all tests, 1..8 = run only that test
    parameter SEL = 0;

    // ---------- Clock, reset, test inputs ----------
    reg clk = 0, rst = 1, start = 0, test_en = 0;
    always #5 clk = ~clk;                       // 10 ns period

    // normal (functional) aaccess
    reg        func_we = 0, func_re = 0;
    reg [3:0]  func_addr = 0;
    reg [7:0]  func_din  = 0;

    // fault configuration
    reg        fault_en = 0;
    reg [2:0]  fault_type = 0;
    reg [3:0]  fault_addr = 0;
    reg [2:0]  fault_bit = 0;
    reg [3:0]  aggressor_addr = 0, victim_addr = 0;
    reg [2:0]  victim_bit = 0;

    // ---------- Connections between MBIST and SRAM ----------
    wire        mem_we, mem_re;
    wire [3:0]  mem_addr;
    wire [7:0]  mem_din, mem_dout;

    wire        busy, test_done, test_pass, test_fail;
    wire [3:0]  fail_addr, fail_step;
    wire [7:0]  fail_cnt;
    wire [11:0] cycle_cnt;
    wire [1:0]  dbg_state;
    wire [3:0]  dbg_step;
    wire [7:0]  dbg_exp;
    wire        dbg_is_read, dbg_mismatch;

    mbist_top dut (
        .clk(clk), .rst(rst), .test_en(test_en), .start(start),
        .func_we(func_we), .func_re(func_re), .func_addr(func_addr), .func_din(func_din),
        .mem_we(mem_we), .mem_re(mem_re), .mem_addr(mem_addr), .mem_din(mem_din),
        .mem_dout(mem_dout),
        .busy(busy), .test_done(test_done), .test_pass(test_pass), .test_fail(test_fail),
        .fail_addr(fail_addr), .fail_step(fail_step), .fail_cnt(fail_cnt),
        .cycle_cnt(cycle_cnt),
        .dbg_state(dbg_state), .dbg_step(dbg_step), .dbg_exp(dbg_exp),
        .dbg_is_read(dbg_is_read), .dbg_mismatch(dbg_mismatch)
    );

    sram_16x8_fi mem (
        .clk(clk), .rst(rst), .we(mem_we), .re(mem_re),
        .addr(mem_addr), .din(mem_din), .dout(mem_dout),
        .fault_en(fault_en), .fault_type(fault_type),
        .fault_addr(fault_addr), .fault_bit(fault_bit),
        .aggressor_addr(aggressor_addr), .victim_addr(victim_addr), .victim_bit(victim_bit)
    );

    // ---------- Extra signals for the waveform ----------
    reg [3:0]     test_id = 0;      // 1..7 = BIST tests, 8 = normal mode, 0 = quiet pass
    reg [8*5-1:0] state_name;

    always @* begin
        case (dbg_state)
            2'd0:    state_name = "IDLE";
            2'd1:    state_name = "ISSUE";
            2'd2:    state_name = "CHECK";
            2'd3:    state_name = "ADV";
            default: state_name = "?";
        endcase
    end

    // ---------- One complete BIST run ----------
    integer cycles;
    integer n_ok, n_total;

    task run_bist;
        begin
            test_en = 1;
            @(negedge clk); rst = 1;
            @(negedge clk); rst = 0;
            @(negedge clk); start = 1;
            @(negedge clk); start = 0;
            cycles = 0;
            while (!test_done && cycles < 4000) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            @(negedge clk);
            test_en = 0;
        end
    endtask

    // ---------- Test 1: no fault ----------
    task run_nofault;
        begin
            test_id = 1;
            fault_en = 0;
            run_bist;
            n_total = n_total + 1;
            if (test_pass && !test_fail && fail_cnt == 0 && cycle_cnt == 12'd896) begin
                n_ok = n_ok + 1;
                $display("TEST 1 NO FAULT : PASS  cycle_cnt=%0d (hand count 896)", cycle_cnt);
            end
            else
                $display("TEST 1 NO FAULT : WRONG pass=%0d fail=%0d fail_cnt=%0d cycle_cnt=%0d (hand count 896)",
                         test_pass, test_fail, fail_cnt, cycle_cnt);
            test_id = 0;
            repeat (10) @(negedge clk);
        end
    endtask

    // ---------- Faulty run: quiet fault-free pass first (all cells = 0), then the fault ----------
    task run_fault;
        input [3:0]     id;
        input [2:0]     ftype;
        input [3:0]     faddr;
        input [2:0]     fbit;
        input [3:0]     agg;
        input [3:0]     vic;
        input [2:0]     vbit;
        input [3:0]     exp_addr;    // hand-traced first-fail address
        input [3:0]     exp_step;    // hand-traced first-fail step
        input [7:0]     exp_cnt;     // hand-traced number of failing reads
        input [8*8-1:0] name;
        begin
            test_id = 0;
            fault_en = 0;
            run_bist;

            test_id = id;
            fault_type = ftype; fault_addr = faddr; fault_bit = fbit;
            aggressor_addr = agg; victim_addr = vic; victim_bit = vbit;
            fault_en = 1;
            run_bist;

            n_total = n_total + 1;
            if (test_fail && fail_addr == exp_addr && fail_step == exp_step && fail_cnt == exp_cnt) begin
                n_ok = n_ok + 1;
                $display("TEST %0d %0s type=%0d : DETECTED first fail addr=%0d step=S%0d fail_cnt=%0d (matches hand trace)",
                         id, name, ftype, fail_addr, fail_step, fail_cnt);
            end
            else if (test_fail)
                $display("TEST %0d %0s type=%0d : DETECTED but differs from hand trace: addr=%0d step=S%0d fail_cnt=%0d (expected addr=%0d step=S%0d fail_cnt=%0d)",
                         id, name, ftype, fail_addr, fail_step, fail_cnt, exp_addr, exp_step, exp_cnt);
            else
                $display("TEST %0d %0s type=%0d : MISSED", id, name, ftype);

            fault_en = 0;
            test_id = 0;
            repeat (10) @(negedge clk);
        end
    endtask

    // ---------- Normal (functional) write then read ----------
    task func_test;
        input [3:0] a;
        input [7:0] d;
        begin
            test_id = 8;
            test_en = 0;
            fault_en = 0;
            @(negedge clk); rst = 1;
            @(negedge clk); rst = 0;
            @(negedge clk); func_we = 1; func_addr = a; func_din = d;   // write
            @(negedge clk); func_we = 0; func_re = 1;                   // read
            @(negedge clk); func_re = 0;                                // data is valid now
            n_total = n_total + 1;
            if (mem_dout === d) begin
                n_ok = n_ok + 1;
                $display("TEST 8 NORMAL MODE : wrote %h at addr %0d, read back %h --> PASS", d, a, mem_dout);
            end
            else
                $display("TEST 8 NORMAL MODE : wrote %h at addr %0d, read back %h --> WRONG", d, a, mem_dout);
            test_id = 0;
            repeat (10) @(negedge clk);
        end
    endtask

    // ---------- Main ----------
    initial begin
        n_ok = 0;
        n_total = 0;

        $dumpfile("dump.vcd");        // used by GTKWave / EPWave; Vivado shows waveforms by itself
        $dumpvars(0, tb_mbist);

        $display("fault_type legend: 1=SA0 2=SA1 3=TF(0->1) 4=TF(1->0) 5=DRDF 6=CFin");

        #20;

        //                                       id  type faddr fbit agg vic vbit  exp_addr exp_step exp_cnt name
        if (SEL==0 || SEL==1) run_nofault;
        if (SEL==0 || SEL==2) run_fault(4'd2, 3'd1, 4'd5,  3'd3, 4'd0, 4'd0, 3'd0, 4'd5,  4'd2, 8'd7, "SA0");
        if (SEL==0 || SEL==3) run_fault(4'd3, 3'd2, 4'd10, 3'd0, 4'd0, 4'd0, 3'd0, 4'd10, 4'd3, 8'd5, "SA1");
        if (SEL==0 || SEL==4) run_fault(4'd4, 3'd3, 4'd7,  3'd2, 4'd0, 4'd0, 3'd0, 4'd7,  4'd2, 8'd7, "TF_0to1");
        if (SEL==0 || SEL==5) run_fault(4'd5, 3'd4, 4'd12, 3'd6, 4'd0, 4'd0, 3'd0, 4'd12, 4'd3, 8'd5, "TF_1to0");
        if (SEL==0 || SEL==6) run_fault(4'd6, 3'd5, 4'd3,  3'd1, 4'd0, 4'd0, 3'd0, 4'd3,  4'd4, 8'd2, "DRDF");
        if (SEL==0 || SEL==7) run_fault(4'd7, 3'd6, 4'd0,  3'd0, 4'd2, 4'd9, 3'd4, 4'd9,  4'd2, 8'd6, "CFin");
        if (SEL==0 || SEL==8) func_test(4'd3, 8'hA5);

        #50;
        $display("SUMMARY: %0d of %0d tests match the hand trace", n_ok, n_total);
        $finish;
    end

endmodule
