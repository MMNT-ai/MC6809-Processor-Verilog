`timescale 1ns / 1ps

// ============================================================================
// Testbench: tb_ea_unit
// Description: Self-checking testbench for ea_unit covering all required
//              MC6809 addressing modes (INH, IMM, DIR, EXT, IDX, REL).
// ============================================================================

module tb_ea_unit;

    // Testbench signals (reg for inputs, wire for outputs)
    reg  [2:0]  addr_mode;
    reg  [15:0] pc_val;
    reg  [7:0]  dp_val;
    reg  [15:0] x_val;
    reg  [7:0]  byte1;
    reg  [7:0]  byte2;
    wire [15:0] ea_out;

    // Addressing Mode constants matching DUT
    localparam MODE_INH = 3'b000;
    localparam MODE_IMM = 3'b001;
    localparam MODE_DIR = 3'b010;
    localparam MODE_EXT = 3'b011;
    localparam MODE_IDX = 3'b100;
    localparam MODE_REL = 3'b101;

    integer pass_count = 0;
    integer fail_count = 0;

    // Instantiate the Device Under Test (DUT)
    ea_unit dut (
        .addr_mode (addr_mode),
        .pc_val    (pc_val),
        .dp_val    (dp_val),
        .x_val     (x_val),
        .byte1     (byte1),
        .byte2     (byte2),
        .ea_out    (ea_out)
    );

    // Helper task to verify output and print result
    task check_ea;
        input [15:0] expected_ea;
        input [255:0] test_name;
        begin
            #10; // Wait 10ns for combinational propagation
            if (ea_out === expected_ea) begin
                $display("[PASS] %0s | Expected: 0x%04h, Got: 0x%04h", test_name, expected_ea, ea_out);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s | Expected: 0x%04h, Got: 0x%04h", test_name, expected_ea, ea_out);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // Stimulus block
    initial begin
        $display("=========================================================");
        $display("Starting MC6809 EA Unit Simulation...");
        $display("=========================================================");

        // Initialize base register values
        pc_val    = 16'h0200;
        dp_val    = 8'h10;
        x_val     = 16'h1000;
        byte1     = 8'h00;
        byte2     = 8'h00;
        addr_mode = MODE_INH;

        // 1. Inherent Mode (e.g., INCA)
        addr_mode = MODE_INH;
        check_ea(16'h0000, "Inherent Mode (INCA)");

        // 2. Immediate Mode (e.g., LDA #$25)
        addr_mode = MODE_IMM;
        byte1     = 8'h25;
        check_ea(16'h0000, "Immediate Mode (LDA #$25)");

        // 3. Direct Mode (e.g., LDA $50 with DP = 0x10 -> 0x1050)
        addr_mode = MODE_DIR;
        dp_val    = 8'h10;
        byte1     = 8'h50;
        check_ea(16'h1050, "Direct Mode (DP=0x10, byte1=0x50)");

        // 4. Extended Mode (e.g., STA $2040 -> Big-Endian 0x2040)
        addr_mode = MODE_EXT;
        byte1     = 8'h20;
        byte2     = 8'h40;
        check_ea(16'h2040, "Extended Mode (0x2040)");

        // 5a. Indexed Mode: 5-bit positive offset (LDA 5,X -> 0x1000 + 5 = 0x1005)
        addr_mode = MODE_IDX;
        x_val     = 16'h1000;
        byte1     = 8'b0000_0101; // bit[7]=0, offset = +5
        check_ea(16'h1005, "Indexed 5-bit Pos (+5,X)");

        // 5b. Indexed Mode: 5-bit negative offset (LDA -2,X -> 0x1000 - 2 = 0x0FFE)
        byte1     = 8'b0001_1110; // bit[7]=0, offset = -2 (5'b11110)
        check_ea(16'h0FFE, "Indexed 5-bit Neg (-2,X)");

        // 5c. Indexed Mode: Zero offset (,X -> postbyte 0x84 -> 0x1000)
        byte1     = 8'b1000_0100; // bit[7]=1, byte1[4:0]=00100
        check_ea(16'h1000, "Indexed Zero Offset (,X)");

        // 5d. Indexed Mode: 8-bit positive offset (LDA $20,X -> 0x1000 + 0x20 = 0x1020)
        byte1     = 8'b1000_1000; // bit[7]=1, byte1[4:0]=01000
        byte2     = 8'h20;        // +32
        check_ea(16'h1020, "Indexed 8-bit Pos (+0x20,X)");

        // 5e. Indexed Mode: 8-bit negative offset (LDA -4,X -> 0x1000 - 4 = 0x0FFC)
        byte1     = 8'b1000_1000;
        byte2     = 8'hFC;        // -4 in Two's Complement
        check_ea(16'h0FFC, "Indexed 8-bit Neg (-4,X)");

        // 5f. Indexed Mode: Default fallback
        byte1     = 8'b1001_1111; // Unsupported postbyte -> fallback to x_val
        check_ea(16'h1000, "Indexed Default Fallback");

        // 6a. Relative Branch Mode: Positive offset (BRA +10 -> 0x0200 + 0x000A = 0x020A)
        addr_mode = MODE_REL;
        pc_val    = 16'h0200;
        byte1     = 8'h0A;        // +10
        check_ea(16'h020A, "Relative Branch Forward (+10)");

        // 6b. Relative Branch Mode: Negative offset (BEQ -4 -> 0x0200 - 4 = 0x01FC)
        byte1     = 8'hFC;        // -4
        check_ea(16'h01FC, "Relative Branch Backward (-4)");

        // 7. Default Mode Fallback
        addr_mode = 3'b111;
        check_ea(16'h0000, "Default Invalid Mode");

        $display("=========================================================");
        $display("Simulation Complete: %0d PASSED, %0d FAILED", pass_count, fail_count);
        $display("=========================================================");
        $finish;
    end

endmodule