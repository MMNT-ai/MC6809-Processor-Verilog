// ============================================================================
// Module:      tb_reg_file
// Description: ModelSim self-checking testbench for MC6809 reg_file.
//              Verifies synchronous reset, PC increment/load, A/B/X writes,
//              CC flag updates, and all 6809 TFR same-size & mixed-size rules.
// ============================================================================
`timescale 1ns / 1ps

module tb_reg_file;

    // Clock and stimulus signals
    reg         clk;
    reg         rst;
    reg         rf_we;
    reg  [1:0]  reg_dst;
    reg  [7:0]  data_in_8;
    reg  [15:0] data_in_16;
    reg  [7:0]  cc_in;
    reg         cc_we;
    reg         pc_inc;
    reg         pc_load_en;
    reg  [15:0] pc_new;
    reg         tfr_en;
    reg  [7:0]  tfr_postbyte;

    // DUT outputs
    wire [7:0]  reg_a;
    wire [7:0]  reg_b;
    wire [15:0] reg_x;
    wire [15:0] reg_y;
    wire [15:0] reg_u;
    wire [15:0] reg_s;
    wire [15:0] reg_pc;
    wire [7:0]  reg_dp;
    wire [7:0]  reg_cc;

    // Error tracking
    integer errors;

    // TFR 4-bit register code constants for readable postbyte construction
    localparam [3:0] R_D  = 4'b0000;
    localparam [3:0] R_X  = 4'b0001;
    localparam [3:0] R_Y  = 4'b0010;
    localparam [3:0] R_U  = 4'b0011;
    localparam [3:0] R_S  = 4'b0100;
    localparam [3:0] R_PC = 4'b0101;
    localparam [3:0] R_A  = 4'b1000;
    localparam [3:0] R_B  = 4'b1001;
    localparam [3:0] R_CC = 4'b1010;
    localparam [3:0] R_DP = 4'b1011;

    // Instantiate the Device Under Test (DUT)
    reg_file dut (
        .clk          (clk),
        .rst          (rst),
        .rf_we        (rf_we),
        .reg_dst      (reg_dst),
        .data_in_8    (data_in_8),
        .data_in_16   (data_in_16),
        .cc_in        (cc_in),
        .cc_we        (cc_we),
        .pc_inc       (pc_inc),
        .pc_load_en   (pc_load_en),
        .pc_new       (pc_new),
        .tfr_en       (tfr_en),
        .tfr_postbyte (tfr_postbyte),
        .reg_a        (reg_a),
        .reg_b        (reg_b),
        .reg_x        (reg_x),
        .reg_y        (reg_y),
        .reg_u        (reg_u),
        .reg_s        (reg_s),
        .reg_pc       (reg_pc),
        .reg_dp       (reg_dp),
        .reg_cc       (reg_cc)
    );

    // 100 MHz clock generation (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Helper task to clear all control inputs to idle state
    task clear_controls;
        begin
            rf_we        = 1'b0;
            reg_dst      = 2'b11;
            data_in_8    = 8'h00;
            data_in_16   = 16'h0000;
            cc_in        = 8'h00;
            cc_we        = 1'b0;
            pc_inc       = 1'b0;
            pc_load_en   = 1'b0;
            pc_new       = 16'h0000;
            tfr_en       = 1'b0;
            tfr_postbyte = 8'h00;
        end
    endtask

    // Helper task to advance one clock edge and allow non-blocking assignments to settle
    task step_clk;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    // Self-checking assertion tasks
    task check_8;
        input [127:0] label;
        input [7:0]   actual;
        input [7:0]   expected;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: expected 8'h%02h, got 8'h%02h (time %0t)",
                         label, expected, actual, $time);
                errors = errors + 1;
            end
        end
    endtask

    task check_16;
        input [127:0] label;
        input [15:0]  actual;
        input [15:0]  expected;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: expected 16'h%04h, got 16'h%04h (time %0t)",
                         label, expected, actual, $time);
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        rst    = 1'b0;
        clear_controls();

        // --------------------------------------------------------------------
        // TEST 1: Synchronous Reset Verification
        // --------------------------------------------------------------------
        $display("=== TEST 1: Synchronous Reset ===");
        rst = 1'b1;
        step_clk();
        rst = 1'b0;

        check_8 ("RST reg_a",  reg_a,  8'h00);
        check_8 ("RST reg_b",  reg_b,  8'h00);
        check_16("RST reg_x",  reg_x,  16'h0000);
        check_16("RST reg_y",  reg_y,  16'h0000);
        check_16("RST reg_u",  reg_u,  16'h0000);
        check_16("RST reg_s",  reg_s,  16'h0000);
        check_16("RST reg_pc", reg_pc, 16'h0000);
        check_8 ("RST reg_dp", reg_dp, 8'h00);
        check_8 ("RST reg_cc", reg_cc, 8'h00);

        // --------------------------------------------------------------------
        // TEST 2: Standard Destination Writes (A, B, X, and None)
        // --------------------------------------------------------------------
        $display("=== TEST 2: A, B, and X Writes ===");
        // Write 8'h3C to A (reg_dst = 2'b00)
        rf_we     = 1'b1;
        reg_dst   = 2'b00;
        data_in_8 = 8'h3C;
        step_clk();
        check_8("Write A", reg_a, 8'h3C);

        // Write 8'hA5 to B (reg_dst = 2'b01) -> D should now be 16'h3CA5
        reg_dst   = 2'b01;
        data_in_8 = 8'hA5;
        step_clk();
        check_8 ("Write B",   reg_b,          8'hA5);
        check_16("Concat D",  {reg_a, reg_b}, 16'h3CA5);

        // Write 16'h1234 to X (reg_dst = 2'b10)
        reg_dst    = 2'b10;
        data_in_16 = 16'h1234;
        step_clk();
        check_16("Write X", reg_x, 16'h1234);

        // reg_dst = 2'b11 (no write) even with rf_we = 1
        reg_dst    = 2'b11;
        data_in_8  = 8'hFF;
        data_in_16 = 16'hFFFF;
        step_clk();
        check_8 ("Hold A", reg_a, 8'h3C);
        check_8 ("Hold B", reg_b, 8'hA5);
        check_16("Hold X", reg_x, 16'h1234);

        // rf_we = 0 prevents write even with valid reg_dst
        rf_we     = 1'b0;
        reg_dst   = 2'b00;
        data_in_8 = 8'h99;
        step_clk();
        check_8("Hold A (rf_we=0)", reg_a, 8'h3C);
        clear_controls();

        // --------------------------------------------------------------------
        // TEST 3: Condition Code (CC) Updates {E, F, H, I, N, Z, V, C}
        // --------------------------------------------------------------------
        $display("=== TEST 3: Condition Code (CC) Updates ===");
        // Set E=1, I=1, N=1, C=1 -> 8'b1001_1001 = 8'h99
        cc_we = 1'b1;
        cc_in = 8'b1001_1001;
        step_clk();
        check_8("Update CC", reg_cc, 8'h99);

        // Hold CC when cc_we = 0
        cc_we = 1'b0;
        cc_in = 8'h00;
        step_clk();
        check_8("Hold CC", reg_cc, 8'h99);
        clear_controls();

        // --------------------------------------------------------------------
        // TEST 4: Program Counter (PC) Increment and Load
        // --------------------------------------------------------------------
        $display("=== TEST 4: PC Increment and Load ===");
        pc_inc = 1'b1;
        step_clk();
        check_16("PC inc +1", reg_pc, 16'h0001);
        step_clk();
        check_16("PC inc +2", reg_pc, 16'h0002);

        // Load new PC address (pc_load_en overrides pc_inc)
        pc_load_en = 1'b1;
        pc_new     = 16'hC000;
        step_clk();
        check_16("PC load 0xC000", reg_pc, 16'hC000);

        // Increment from loaded address
        pc_load_en = 1'b0;
        pc_inc     = 1'b1;
        step_clk();
        check_16("PC inc 0xC001", reg_pc, 16'hC001);
        clear_controls();

        // --------------------------------------------------------------------
        // TEST 5: TFR r0, r1 (Opcode 8'h1F) - Same-Size and Mixed-Size Rules
        // --------------------------------------------------------------------
        $display("=== TEST 5: TFR Transfers ===");
        // Current state: A=8'h3C, B=8'hA5 (D=16'h3CA5), X=16'h1234, CC=8'h99

        // 5a. Verify TFR does nothing if rf_we == 0
        tfr_en       = 1'b1;
        rf_we        = 1'b0;
        tfr_postbyte = {R_A, R_B};
        step_clk();
        check_8("TFR gated by rf_we", reg_b, 8'hA5);

        // 5b. Same-size 8 -> 8: TFR A, B (B becomes 8'h3C)
        rf_we        = 1'b1;
        tfr_postbyte = {R_A, R_B};
        step_clk();
        check_8("TFR A -> B (8->8)", reg_b, 8'h3C);

        // 5c. Same-size 8 -> 8: TFR CC, DP (DP becomes 8'h99)
        tfr_postbyte = {R_CC, R_DP};
        step_clk();
        check_8("TFR CC -> DP (8->8)", reg_dp, 8'h99);

        // 5d. Same-size 16 -> 16: TFR X, Y (Y becomes 16'h1234)
        tfr_postbyte = {R_X, R_Y};
        step_clk();
        check_16("TFR X -> Y (16->16)", reg_y, 16'h1234);

        // 5e. Same-size 16 -> 16: TFR D, U (D is {8'h3C, 8'h3C} = 16'h3C3C)
        tfr_postbyte = {R_D, R_U};
        step_clk();
        check_16("TFR D -> U (16->16)", reg_u, 16'h3C3C);

        // 5f. Mixed-size 16 -> 8 (takes LSB): TFR X, A (X=16'h1234 -> A=8'h34)
        tfr_postbyte = {R_X, R_A};
        step_clk();
        check_8("TFR X -> A (16->8 LSB)", reg_a, 8'h34);

        // 5g. Mixed-size 8 -> 16 with A/B (MSB=8'hFF, LSB=src): TFR A, S (S=16'hFF34)
        tfr_postbyte = {R_A, R_S};
        step_clk();
        check_16("TFR A -> S (8->16 A)", reg_s, 16'hFF34);

        // 5h. Mixed-size 8 -> 16 with B into D: TFR B, D (B=8'h3C -> D=16'hFF3C)
        tfr_postbyte = {R_B, R_D};
        step_clk();
        check_16("TFR B -> D (8->16 B)", {reg_a, reg_b}, 16'hFF3C);

        // 5i. Mixed-size 8 -> 16 with CC (duplicates CC): TFR CC, X (CC=8'h99 -> X=16'h9999)
        tfr_postbyte = {R_CC, R_X};
        step_clk();
        check_16("TFR CC -> X (8->16 CC)", reg_x, 16'h9999);

        // 5j. Mixed-size 8 -> 16 with DP (duplicates DP): TFR DP, PC (DP=8'h99 -> PC=16'h9999)
        tfr_postbyte = {R_DP, R_PC};
        step_clk();
        check_16("TFR DP -> PC (8->16 DP)", reg_pc, 16'h9999);

        // 5k. Mid-operation synchronous reset check
        clear_controls();
        rst = 1'b1;
        step_clk();
        rst = 1'b0;
        check_16("Mid-sim RST reg_pc", reg_pc, 16'h0000);
        check_16("Mid-sim RST reg_x",  reg_x,  16'h0000);
        check_8 ("Mid-sim RST reg_cc", reg_cc, 8'h00);

        // --------------------------------------------------------------------
        // Final Summary
        // --------------------------------------------------------------------
        if (errors == 0) begin
            $display("==================================================");
            $display("ALL MC6809 REG_FILE TESTS PASSED SUCCESSFULLY!");
            $display("==================================================");
        end else begin
            $display("==================================================");
            $display("TESTBENCH FAILED WITH %0d ERROR(S).", errors);
            $display("==================================================");
        end

        $stop;
    end

endmodule
