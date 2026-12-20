`timescale 1ns/1ps
module tb_control_fsm;

    reg        clk, rst;
    reg  [1:0] instr_bytes;
    reg  [2:0] addr_mode;
    reg        mem_read, mem_write, is_16bit, reg_write_en, tfr_en, branch_taken;
    wire       ir_load, b1_load, b2_load, pc_inc, pc_load_en;
    wire [1:0] addr_sel;
    wire       mem_we, rf_we, cc_we, temp_hi_load;

    control_fsm dut (
        .clk(clk), .rst(rst), .instr_bytes(instr_bytes), .addr_mode(addr_mode),
        .mem_read(mem_read), .mem_write(mem_write), .is_16bit(is_16bit),
        .reg_write_en(reg_write_en), .tfr_en(tfr_en), .branch_taken(branch_taken),
        .ir_load(ir_load), .b1_load(b1_load), .b2_load(b2_load), .pc_inc(pc_inc),
        .pc_load_en(pc_load_en), .addr_sel(addr_sel), .mem_we(mem_we),
        .rf_we(rf_we), .cc_we(cc_we), .temp_hi_load(temp_hi_load)
    );

    localparam [2:0] S_FETCH_OP=0, S_DECODE=1, S_FETCH_B1=2, S_FETCH_B2=3,
                     S_EXECUTE=4, S_MEM_BYTE2=5, S_WRITEBACK=6;
    localparam [2:0] INH=3'b000, IMM=3'b001, DIR=3'b010, EXT=3'b011,
                     IDX=3'b100, REL=3'b101;

    integer errors = 0;
    integer checks = 0;

    // 100 MHz clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Check one cycle, then advance to the next falling edge
    task chk;
        input [2:0] s;
        input ir, b1, b2, pci, pcl;
        input [1:0] as;
        input mwe, rfw, ccw, thi;
        reg [13:0] exp_v, act_v;
        begin
            exp_v = {s, ir, b1, b2, pci, pcl, as, mwe, rfw, ccw, thi};
            act_v = {dut.state, ir_load, b1_load, b2_load, pc_inc, pc_load_en,
                     addr_sel, mem_we, rf_we, cc_we, temp_hi_load};
            checks = checks + 1;
            if (act_v !== exp_v) begin
                errors = errors + 1;
                $display("[FAIL] t=%0t state exp=%0d got=%0d | exp=%b got=%b",
                         $time, s, dut.state, exp_v[10:0], act_v[10:0]);
            end
            @(negedge clk);
        end
    endtask

    // Set the decoder inputs for the next instruction
    task setup;
        input [1:0] nb;
        input [2:0] mode;
        input mr, mw, b16, rwe, tfr, btk;
        begin
            instr_bytes = nb; addr_mode = mode; mem_read = mr; mem_write = mw;
            is_16bit = b16; reg_write_en = rwe; tfr_en = tfr; branch_taken = btk;
        end
    endtask

    // Common prefix states
    task fetch_decode;
        begin
            //   state        ir b1 b2 pci pcl  as   mwe rf cc thi
            chk(S_FETCH_OP,   1, 0, 0, 1,  0,  2'b00, 0, 0, 0, 0);
            chk(S_DECODE,     0, 0, 0, 0,  0,  2'b00, 0, 0, 0, 0);
        end
    endtask

    initial begin
        setup(1, INH, 0,0,0,0,0,0);
        rst = 1;
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;                    // state is S_FETCH_OP here
        chk(S_FETCH_OP, 1,0,0,1,0, 2'b00, 0,0,0,0);   // reset state check
        // The check above advanced one cycle; state is now S_DECODE.
        // Re-synchronise cleanly by applying reset again.
        @(negedge clk); rst = 1; @(negedge clk); rst = 0;

        // ---- 1. One-byte instruction (e.g. INCA): rf_we & cc_we ----
        $display("TEST 1: 1-byte INH");
        setup(1, INH, 0,0,0,1,0,0);
        fetch_decode;
        chk(S_EXECUTE,    0,0,0,0,0, 2'b00, 0,1,1,0);

        // ---- 2. Two-byte immediate (e.g. LDA #imm) ----
        $display("TEST 2: 2-byte IMM");
        setup(2, IMM, 0,0,0,1,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b00, 0,1,1,0);

        // ---- 2b. TFR (2-byte, cc_we must stay 0) ----
        $display("TEST 2b: TFR");
        setup(2, IMM, 0,0,0,1,1,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b00, 0,1,0,0);

        // ---- 3. Three-byte immediate (e.g. LDX #imm16) ----
        $display("TEST 3: 3-byte IMM (LDX #)");
        setup(3, IMM, 0,0,1,1,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_FETCH_B2,   0,0,1,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b00, 0,1,1,0);

        // ---- 4. Memory read, 8-bit (e.g. LDA direct) ----
        $display("TEST 4: 8-bit memory read");
        setup(2, DIR, 1,0,0,1,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b01, 0,0,0,0);
        chk(S_WRITEBACK,  0,0,0,0,0, 2'b01, 0,1,1,0);

        // ---- 5. 16-bit LDX from memory (extended) ----
        $display("TEST 5: LDX extended (16-bit memory read)");
        setup(3, EXT, 1,0,1,1,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_FETCH_B2,   0,0,1,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b01, 0,0,0,1);
        chk(S_MEM_BYTE2,  0,0,0,0,0, 2'b10, 0,1,1,0);

        // ---- 6. Memory write (e.g. STA direct) ----
        $display("TEST 6: memory write");
        setup(2, DIR, 0,1,0,0,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b01, 1,0,1,0);

        // ---- 7a. Branch taken ----
        $display("TEST 7a: branch taken");
        setup(2, REL, 0,0,0,0,0,1);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,1, 2'b00, 0,0,0,0);

        // ---- 7b. Branch not taken ----
        $display("TEST 7b: branch not taken");
        setup(2, REL, 0,0,0,0,0,0);
        fetch_decode;
        chk(S_FETCH_B1,   0,1,0,1,0, 2'b00, 0,0,0,0);
        chk(S_EXECUTE,    0,0,0,0,0, 2'b00, 0,0,0,0);

        // After the last EXECUTE the FSM must be back at FETCH_OP
        chk(S_FETCH_OP,   1,0,0,1,0, 2'b00, 0,0,0,0);

        $display("--------------------------------------------");
        if (errors == 0) $display("ALL %0d CHECKS PASSED", checks);
        else             $display("%0d of %0d CHECKS FAILED", errors, checks);
        $display("--------------------------------------------");
        $stop;
    end

endmodule
