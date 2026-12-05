 `timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05.11.2026 04:56:47
// Design Name: 
// Module Name: project_vl_2
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module sram_16x8 (
    input clk,
    input we,
    input [3:0] addr,
    input [7:0] din,
    output reg [7:0] dout
);
    reg [7:0] mem [0:15];

    always @(posedge clk) begin
        if (we)
            mem[addr] <= din;     // Write operation
        else
            dout <= mem[addr];    // Read operation
    end
endmodule


//============================================================
//  SRAM with fault injection (wraps the normal sram_16x8)
//
//  fault_type : 1 = stuck-at-0      (output bit forced to 0)
//               2 = stuck-at-1      (output bit forced to 1)
//               3 = transition 0->1 (the bit cannot rise)
//               4 = transition 1->0 (the bit cannot fall)
//               5 = DRDF            (read is correct, then the bit flips)
//               6 = CFin            (a change of the aggressor cell inverts
//                                    bit victim_bit of cell victim_addr)
//
//  Faults 1-5 use fault_addr / fault_bit.
//  Fault 6 uses aggressor_addr / victim_addr / victim_bit.
//
//  Where the faults are injected:
//    * stuck-at   : on the read data coming out of the SRAM
//    * transition : on the data going into the SRAM
//    * DRDF, CFin : an extra write into the SRAM, done in the idle
//                   cycle the BIST leaves after every access
//============================================================
module sram_16x8_fi (
    input        clk,
    input        rst,                // clears the pending-write flag
    input        we,
    input        re,                 // read enable: marks real reads (needed for DRDF)
    input  [3:0] addr,
    input  [7:0] din,
    output [7:0] dout,

    input        fault_en,
    input  [2:0] fault_type,
    input  [3:0] fault_addr,
    input  [2:0] fault_bit,
    input  [3:0] aggressor_addr,
    input  [3:0] victim_addr,
    input  [2:0] victim_bit
);
    // Copy of what the cells really hold (follows every write, including faulty ones)
    reg [7:0] shadow [0:15];

    // Pending extra write (used by DRDF and CFin)
    reg       pend_valid;
    reg [3:0] pend_addr;
    reg [7:0] pend_data;

    reg [3:0] read_addr_q;
    reg [7:0] wr_data_c;

    wire [7:0] bit_mask   = 8'b1 << fault_bit;
    wire [7:0] vic_mask   = 8'b1 << victim_bit;
    wire [7:0] cur        = shadow[addr];          // content of the addressed cell
    wire [7:0] victim_cur = shadow[victim_addr];   // content of the victim cell

    // ---- Location 1: data that really gets written (transition faults) ----
    always @* begin
        wr_data_c = din;
        if (fault_en && addr == fault_addr) begin
            // TF 0->1 : the bit stays 0
            if (fault_type == 3 && ((cur & bit_mask) == 8'h00) && ((din & bit_mask) != 8'h00))
                wr_data_c = (din & ~bit_mask) | (cur & bit_mask);
            // TF 1->0 : the bit stays 1
            else if (fault_type == 4 && ((cur & bit_mask) != 8'h00) && ((din & bit_mask) == 8'h00))
                wr_data_c = (din & ~bit_mask) | (cur & bit_mask);
        end
    end

    // ---- Events that need an extra write later ----
    wire drdf_hit = fault_en && fault_type == 5 && re && (addr == fault_addr);
    wire cfin_hit = fault_en && fault_type == 6 && we &&
                    (addr == aggressor_addr) && (aggressor_addr != victim_addr) &&
                    (cur != din);                      // the aggressor cell changes value

    // ---- Port of the normal SRAM: normal access, or the pending extra write ----
    wire        use_pend = pend_valid && !we && !re;
    wire        in_we    = use_pend ? 1'b1      : we;
    wire [3:0]  in_addr  = use_pend ? pend_addr : addr;
    wire [7:0]  in_din   = use_pend ? pend_data : wr_data_c;
    wire [7:0]  dout_raw;

    sram_16x8 u_sram (
        .clk(clk), .we(in_we), .addr(in_addr), .din(in_din), .dout(dout_raw)
    );

    // ---- Location 3: keep the shadow copy and schedule the extra writes ----
    always @(posedge clk) begin
        read_addr_q <= addr;

        if (rst) begin
            pend_valid <= 1'b0;
        end
        else if (use_pend) begin
            shadow[pend_addr] <= pend_data;
            pend_valid        <= 1'b0;
        end
        else if (we) begin
            shadow[addr] <= wr_data_c;
            if (cfin_hit) begin                        // invert the victim bit
                pend_valid <= 1'b1;
                pend_addr  <= victim_addr;
                pend_data  <= victim_cur ^ vic_mask;
            end
        end
        else if (re) begin
            if (drdf_hit) begin                        // flip the bit after the read
                pend_valid <= 1'b1;
                pend_addr  <= addr;
                pend_data  <= cur ^ bit_mask;
            end
        end
    end

    // ---- Location 2: stuck-at faults act on the read data ----
    assign dout =
        (fault_en && fault_type == 1 && read_addr_q == fault_addr) ? (dout_raw & ~bit_mask) :
        (fault_en && fault_type == 2 && read_addr_q == fault_addr) ? (dout_raw |  bit_mask) :
                                                                       dout_raw;
endmodule


//============================================================
//  Test Mode Control: normal operation or BIST operation
//============================================================
module test_mode_ctrl (
    input        test_en,
    input        bist_busy,
    // normal (functional) side
    input        func_we,
    input        func_re,
    input  [3:0] func_addr,
    input  [7:0] func_din,
    // BIST side
    input        bist_we,
    input        bist_re,
    input  [3:0] bist_addr,
    input  [7:0] bist_din,
    // to memory
    output       mem_we,
    output       mem_re,
    output [3:0] mem_addr,
    output [7:0] mem_din
);
    wire bist_sel = test_en | bist_busy;

    assign mem_we   = bist_sel ? bist_we   : func_we;
    assign mem_re   = bist_sel ? bist_re   : func_re;
    assign mem_addr = bist_sel ? bist_addr : func_addr;
    assign mem_din  = bist_sel ? bist_din  : func_din;
endmodule


//============================================================
//  BIST Controller  (IDLE -> ISSUE -> CHECK -> ADV)
//    ISSUE : the memory operation is driven
//    CHECK : (reads only) read data is valid, the comparator is active
//    ADV   : decide the next operation / address / March step
//============================================================
module bist_ctrl (
    input        clk,
    input        rst,
    input        start,
    input        op_rd,
    input        last_op,
    input        addr_last,
    input        last_step,
    output       we_bist,
    output       re_bist,
    output       check_en,
    output       next_op,
    output       next_addr,
    output       next_step,
    output       finish,
    output       clr,
    output       busy,
    output [1:0] state_o
);
    localparam IDLE = 2'd0, ISSUE = 2'd1, CHECK = 2'd2, ADV = 2'd3;
    reg [1:0] state;

    wire adv = (state == ADV);

    assign busy      = (state != IDLE);
    assign clr       = (state == IDLE) && start;
    assign we_bist   = (state == ISSUE) && !op_rd;
    assign re_bist   = (state == ISSUE) &&  op_rd;
    assign check_en  = (state == CHECK);
    assign next_op   = adv && !last_op;
    assign next_addr = adv &&  last_op && !addr_last;
    assign next_step = adv &&  last_op &&  addr_last && !last_step;
    assign finish    = adv &&  last_op &&  addr_last &&  last_step;
    assign state_o   = state;

    always @(posedge clk) begin
        if (rst)
            state <= IDLE;
        else begin
            case (state)
                IDLE:    if (start) state <= ISSUE;
                ISSUE:   state <= op_rd ? CHECK : ADV;
                CHECK:   state <= ADV;
                ADV:     state <= finish ? IDLE : ISSUE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
        
        
        
  //============================================================
//  Pattern Generator  (March mSR+ steps S0..S12)
//    S0  up   w0              S7  up   r1 w0 w1
//    S1  up   w1              S8  down r1 w0
//    S2  up   r1 w0           S9  down r0 w1
//    S3  up   r0              S10 down r1
//    S4  up   r0              S11 down r1
//    S5  up   r0 w1           S12 down r1 w0 r0
//    S6  up   r1 w1                                  = 22N operations
//============================================================
module pattern_gen (
    input            clk,
    input            rst,
    input            clr,
    input            next_op,
    input            next_addr,
    input            next_step,
    output reg [3:0] step,
    output           up,
    output           next_up,
    output           last_step,
    output           last_op,
    output           op_rd,
    output [7:0]     data
);
    reg [1:0] idx;
    reg [1:0] nops;
    reg       rd;
    reg       val;

    always @* begin
        nops = 2'd1; rd = 1'b0; val = 1'b0;
        case (step)
            4'd0:  begin nops = 1; rd = 0; val = 0; end                       // w0
            4'd1:  begin nops = 1; rd = 0; val = 1; end                       // w1
            4'd2:  begin nops = 2; if (idx==0) begin rd=1; val=1; end         // r1
                                   else        begin rd=0; val=0; end end     // w0
            4'd3:  begin nops = 1; rd = 1; val = 0; end                       // r0
            4'd4:  begin nops = 1; rd = 1; val = 0; end                       // r0
            4'd5:  begin nops = 2; if (idx==0) begin rd=1; val=0; end         // r0
                                   else        begin rd=0; val=1; end end     // w1
            4'd6:  begin nops = 2; if (idx==0) begin rd=1; val=1; end         // r1
                                   else        begin rd=0; val=1; end end     // w1
            4'd7:  begin nops = 3; if (idx==0)      begin rd=1; val=1; end    // r1
                                   else if (idx==1) begin rd=0; val=0; end    // w0
                                   else             begin rd=0; val=1; end end // w1
            4'd8:  begin nops = 2; if (idx==0) begin rd=1; val=1; end         // r1
                                   else        begin rd=0; val=0; end end     // w0
            4'd9:  begin nops = 2; if (idx==0) begin rd=1; val=0; end         // r0
                                   else        begin rd=0; val=1; end end     // w1
            4'd10: begin nops = 1; rd = 1; val = 1; end                       // r1
            4'd11: begin nops = 1; rd = 1; val = 1; end                       // r1
            4'd12: begin nops = 3; if (idx==0)      begin rd=1; val=1; end    // r1
                                   else if (idx==1) begin rd=0; val=0; end    // w0
                                   else             begin rd=1; val=0; end end // r0
            default: begin nops = 1; rd = 0; val = 0; end
        endcase
    end

    assign op_rd     = rd;
    assign data      = val ? 8'hFF : 8'h00;
    assign up        = (step <= 4'd7);
    assign next_up   = (step <  4'd7);
    assign last_step = (step == 4'd12);
    assign last_op   = ((idx + 1) >= nops);

    always @(posedge clk) begin
        if (rst || clr) begin
            step <= 4'd0;
            idx  <= 2'd0;
        end else if (next_op) begin
            idx <= idx + 1;
        end else if (next_addr) begin
            idx <= 2'd0;
        end else if (next_step) begin
            idx  <= 2'd0;
            step <= step + 1;
        end
    end
endmodule      
        
        
        
 //============================================================
//  Address Generator  (up/down counter, 0..15)
//============================================================
module addr_gen (
    input            clk,
    input            rst,
    input            clr,
    input            up,
    input            next_up,
    input            next_addr,
    input            next_step,
    output reg [3:0] addr,
    output           addr_last
);
    assign addr_last = up ? (addr == 4'd15) : (addr == 4'd0);

    always @(posedge clk) begin
        if (rst || clr)
            addr <= 4'd0;
        else if (next_addr)
            addr <= up ? (addr + 1) : (addr - 1);
        else if (next_step)
            addr <= next_up ? 4'd0 : 4'd15;
    end
endmodule       
        
        
        
     //============================================================
//  Data Comparator
//============================================================
module data_comp (
    input        check_en,
    input  [7:0] dout,
    input  [7:0] expected,
    output       mismatch
);
    assign mismatch = check_en && (dout != expected);
endmodule   
        
        
        
  //============================================================
//  Fault Logger  (first fail address, first fail step, fail count)
//============================================================
module fault_logger (
    input            clk,
    input            rst,
    input            clr,
    input            mismatch,
    input      [3:0] addr,
    input      [3:0] step,
    output reg       fail,
    output reg [3:0] fail_addr,
    output reg [3:0] fail_step,
    output reg [7:0] fail_cnt
);
    always @(posedge clk) begin
        if (rst || clr) begin
            fail      <= 1'b0;
            fail_addr <= 4'd0;
            fail_step <= 4'd0;
            fail_cnt  <= 8'd0;
        end else if (mismatch) begin
            if (!fail) begin
                fail_addr <= addr;
                fail_step <= step;
            end
            fail     <= 1'b1;
            fail_cnt <= fail_cnt + 1'b1;
        end
    end
endmodule      
        
        
        
        
//============================================================
//  Status Monitor  (done flag + cycle counter)
//============================================================
module status_monitor (
    input             clk,
    input             rst,
    input             clr,
    input             busy,
    input             finish,
    output reg        done,
    output reg [11:0] cycle_cnt
);
    always @(posedge clk) begin
        if (rst || clr) begin
            done      <= 1'b0;
            cycle_cnt <= 12'd0;
        end else begin
            if (busy)   cycle_cnt <= cycle_cnt + 1'b1;
            if (finish) done      <= 1'b1;
        end
    end
endmodule        
        
        
        
      //============================================================
//  Pass / Fail Indicator
//============================================================
module pass_fail_ind (
    input  done,
    input  fail,
    output test_done,
    output test_pass,
    output test_fail
);
    assign test_done = done;
    assign test_pass = done & ~fail;
    assign test_fail = fail;
endmodule  
        



//============================================================
//  MBIST TOP  - connects the 8 BIST blocks.
//  The SRAM is NOT inside this module: the memory interface
//  (mem_we, mem_re, mem_addr, mem_din, mem_dout) goes to sram_16x8_fi.
//============================================================
module mbist_top (
    input         clk,
    input         rst,
    input         test_en,
    input         start,
    // normal (functional) access
    input         func_we,
    input         func_re,
    input  [3:0]  func_addr,
    input  [7:0]  func_din,
    // memory interface
    output        mem_we,
    output        mem_re,
    output [3:0]  mem_addr,
    output [7:0]  mem_din,
    input  [7:0]  mem_dout,
    // results
    output        busy,
    output        test_done,
    output        test_pass,
    output        test_fail,
    output [3:0]  fail_addr,
    output [3:0]  fail_step,
    output [7:0]  fail_cnt,
    output [11:0] cycle_cnt,
    // debug
    output [1:0]  dbg_state,
    output [3:0]  dbg_step,
    output [7:0]  dbg_exp,
    output        dbg_is_read,
    output        dbg_mismatch
);
    wire        start_g = start & test_en;
    wire        we_bist, re_bist, check_en;
    wire        next_op, next_addr, next_step, finish, clr;
    wire        op_rd, last_op, last_step, addr_last, up, next_up;
    wire [3:0]  step, bist_addr;
    wire [7:0]  pat_data;
    wire        mismatch, fail, done;

    bist_ctrl u_ctrl (
        .clk(clk), .rst(rst), .start(start_g),
        .op_rd(op_rd), .last_op(last_op), .addr_last(addr_last), .last_step(last_step),
        .we_bist(we_bist), .re_bist(re_bist), .check_en(check_en),
        .next_op(next_op), .next_addr(next_addr), .next_step(next_step),
        .finish(finish), .clr(clr), .busy(busy), .state_o(dbg_state)
    );

    pattern_gen u_pat (
        .clk(clk), .rst(rst), .clr(clr),
        .next_op(next_op), .next_addr(next_addr), .next_step(next_step),
        .step(step), .up(up), .next_up(next_up),
        .last_step(last_step), .last_op(last_op),
        .op_rd(op_rd), .data(pat_data)
    );

    addr_gen u_addr (
        .clk(clk), .rst(rst), .clr(clr),
        .up(up), .next_up(next_up), .next_addr(next_addr), .next_step(next_step),
        .addr(bist_addr), .addr_last(addr_last)
    );

    data_comp u_cmp (
        .check_en(check_en), .dout(mem_dout), .expected(pat_data), .mismatch(mismatch)
    );

    fault_logger u_log (
        .clk(clk), .rst(rst), .clr(clr), .mismatch(mismatch),
        .addr(bist_addr), .step(step),
        .fail(fail), .fail_addr(fail_addr), .fail_step(fail_step), .fail_cnt(fail_cnt)
    );

    status_monitor u_stat (
        .clk(clk), .rst(rst), .clr(clr), .busy(busy), .finish(finish),
        .done(done), .cycle_cnt(cycle_cnt)
    );

    pass_fail_ind u_pf (
        .done(done), .fail(fail),
        .test_done(test_done), .test_pass(test_pass), .test_fail(test_fail)
    );

    test_mode_ctrl u_mode (
        .test_en(test_en), .bist_busy(busy),
        .func_we(func_we), .func_re(func_re), .func_addr(func_addr), .func_din(func_din),
        .bist_we(we_bist), .bist_re(re_bist), .bist_addr(bist_addr), .bist_din(pat_data),
        .mem_we(mem_we), .mem_re(mem_re), .mem_addr(mem_addr), .mem_din(mem_din)
    );

    assign dbg_step     = step;
    assign dbg_exp      = pat_data;
    assign dbg_is_read  = op_rd;
    assign dbg_mismatch = mismatch;
endmodule
