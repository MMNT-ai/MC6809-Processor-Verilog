
`timescale 1ns/1ps

module tb_alu;

    reg  [7:0] op_a;
    reg  [7:0] op_b;
    reg  [2:0] alu_op;
    reg  [7:0] cc_in;
    wire [7:0] alu_result;
    wire [7:0] cc_out;

    integer errors;
    integer tests;
    integer i;

    // Operation codes
    localparam [2:0] ALU_PASS_B = 3'b000;
    localparam [2:0] ALU_PASS_A = 3'b001;
    localparam [2:0] ALU_ADD    = 3'b010;
    localparam [2:0] ALU_SUB    = 3'b011;
    localparam [2:0] ALU_AND    = 3'b100;
    localparam [2:0] ALU_OR     = 3'b101;
    localparam [2:0] ALU_INC    = 3'b110;
    localparam [2:0] ALU_CLR    = 3'b111;

    // DUT
    alu dut (
        .op_a      (op_a),
        .op_b      (op_b),
        .alu_op    (alu_op),
        .cc_in     (cc_in),
        .alu_result(alu_result),
        .cc_out    (cc_out)
    );

    // Apply one stimulus and compare against the expected result / cc_out.
    task check;
        input [255:0] name;
        input [2:0]   t_op;
        input [7:0]   t_a;
        input [7:0]   t_b;
        input [7:0]   t_cc_in;
        input [7:0]   exp_res;
        input [7:0]   exp_cc;
        begin
            op_a   = t_a;
            op_b   = t_b;
            alu_op = t_op;
            cc_in  = t_cc_in;
            #5;
            tests = tests + 1;
            if (alu_result !== exp_res || cc_out !== exp_cc) begin
                errors = errors + 1;
                $display("FAIL [%0s] op=%b a=%h b=%h cc_in=%b | result=%h (exp %h) cc_out=%b (exp %b)",
                         name, t_op, t_a, t_b, t_cc_in,
                         alu_result, exp_res, cc_out, exp_cc);
            end else begin
                $display("PASS [%0s] op=%b a=%h b=%h -> result=%h cc=%b",
                         name, t_op, t_a, t_b, alu_result, cc_out);
            end
        end
    endtask

    // Independent behavioural reference model used by the random test.
    // Returns {cc[7:0], result[7:0]}.
    function [15:0] ref_model;
        input [2:0] op;
        input [7:0] a;
        input [7:0] b;
        input [7:0] cc;
        reg [7:0] r;
        reg [7:0] c;
        reg [8:0] t;
        reg       hc;
        begin
            c = cc;
            r = 8'h00;
            case (op)
                ALU_PASS_B: begin r = b; c[3] = r[7]; c[2] = (r == 0); c[1] = 1'b0; end
                ALU_PASS_A: begin r = a; c[3] = r[7]; c[2] = (r == 0); c[1] = 1'b0; end
                ALU_ADD: begin
                    t  = a + b;
                    r  = t[7:0];
                    hc = ((a & 8'h0F) + (b & 8'h0F)) > 8'h0F;
                    c[5] = hc;
                    c[3] = r[7];
                    c[2] = (r == 0);
                    c[1] = (~(a[7] ^ b[7])) & (a[7] ^ r[7]);
                    c[0] = t[8];
                end
                ALU_SUB: begin
                    r  = a - b;
                    c[3] = r[7];
                    c[2] = (r == 0);
                    c[1] = (a[7] ^ b[7]) & (a[7] ^ r[7]);
                    c[0] = (a < b);
                end
                ALU_AND: begin r = a & b; c[3] = r[7]; c[2] = (r == 0); c[1] = 1'b0; end
                ALU_OR:  begin r = a | b; c[3] = r[7]; c[2] = (r == 0); c[1] = 1'b0; end
                ALU_INC: begin
                    r = a + 8'd1;
                    c[3] = r[7];
                    c[2] = (r == 0);
                    c[1] = (a == 8'h7F);
                end
                ALU_CLR: begin r = 8'h00; c[3] = 1'b0; c[2] = 1'b1; c[1] = 1'b0; c[0] = 1'b0; end
            endcase
            ref_model = {c, r};
        end
    endfunction

    reg [15:0] exp;

    initial begin
        errors = 0;
        tests  = 0;
        op_a = 0; op_b = 0; alu_op = 0; cc_in = 0;
        #10;

        $display("=== MC6809 ALU testbench start ===");

        // Bit order: E F H I N Z V C
        // -------------------- ALU_PASS_B (LDA/LDB) --------------------
        // Normal value, E/F/I/H/C preserved (cc_in = 1111_0001 -> only N,Z,V change)
        check("PASS_B pos ", ALU_PASS_B, 8'hAA, 8'h42, 8'b1111_0001, 8'h42, 8'b1111_0001);
        check("PASS_B neg ", ALU_PASS_B, 8'hAA, 8'h80, 8'b1011_0001, 8'h80, 8'b1011_1001);
        check("PASS_B zero", ALU_PASS_B, 8'hAA, 8'h00, 8'b1010_1011, 8'h00, 8'b1010_0101);
        // V is cleared even if it was set, C and H unchanged
        check("PASS_B V=0 ", ALU_PASS_B, 8'h00, 8'h7F, 8'b0010_0011, 8'h7F, 8'b0010_0001);

        // -------------------- ALU_PASS_A (STA/STB) --------------------
        check("PASS_A pos ", ALU_PASS_A, 8'h55, 8'hFF, 8'b0000_0000, 8'h55, 8'b0000_0000);
        check("PASS_A neg ", ALU_PASS_A, 8'hF0, 8'h00, 8'b0010_0001, 8'hF0, 8'b0010_1001);
        check("PASS_A zero", ALU_PASS_A, 8'h00, 8'hFF, 8'b1101_1011, 8'h00, 8'b1101_0101);

        // -------------------- ALU_ADD (ADDA) --------------------
        // Simple add, no flags
        check("ADD simple ", ALU_ADD, 8'h10, 8'h20, 8'b0000_0000, 8'h30, 8'b0000_0000);
        // Half carry: 0x0F + 0x01 = 0x10  -> H=1
        check("ADD half-c ", ALU_ADD, 8'h0F, 8'h01, 8'b0000_0000, 8'h10, 8'b0010_0000);
        // H must be cleared when no nibble carry, even if it was set before
        check("ADD H clr  ", ALU_ADD, 8'h01, 8'h01, 8'b0010_0000, 8'h02, 8'b0000_0000);
        // Carry out + zero: 0xFF + 0x01 = 0x00, C=1, Z=1, H=1
        check("ADD c+zero ", ALU_ADD, 8'hFF, 8'h01, 8'b0000_0000, 8'h00, 8'b0010_0101);
        // Signed overflow pos+pos: 0x7F + 0x01 = 0x80 -> N=1,V=1,H=1
        check("ADD ovf pos", ALU_ADD, 8'h7F, 8'h01, 8'b0000_0000, 8'h80, 8'b0010_1010);
        // Signed overflow neg+neg: 0x80 + 0x80 = 0x00 -> Z=1,V=1,C=1
        check("ADD ovf neg", ALU_ADD, 8'h80, 8'h80, 8'b0000_0000, 8'h00, 8'b0000_0111);
        // Mixed signs never overflow: 0x80 + 0x7F = 0xFF -> N=1
        check("ADD mixed  ", ALU_ADD, 8'h80, 8'h7F, 8'b0000_0000, 8'hFF, 8'b0000_1000);
        // Preserve E,F,I: all set, result 0x01+0x01
        check("ADD keep EFI", ALU_ADD, 8'h01, 8'h01, 8'b1101_0000, 8'h02, 8'b1101_0000);

        // -------------------- ALU_SUB (SUBA/CMPA) --------------------
        // Simple, no borrow
        check("SUB simple ", ALU_SUB, 8'h30, 8'h10, 8'b0000_0000, 8'h20, 8'b0000_0000);
        // Equal -> Z=1, C=0
        check("SUB equal  ", ALU_SUB, 8'h55, 8'h55, 8'b0000_0001, 8'h00, 8'b0000_0100);
        // Borrow: 0x10 - 0x20 = 0xF0, N=1, C=1
        check("SUB borrow ", ALU_SUB, 8'h10, 8'h20, 8'b0000_0000, 8'hF0, 8'b0000_1001);
        // Overflow: 0x80 - 0x01 = 0x7F, V=1 (neg - pos -> pos), C=0
        check("SUB ovf neg", ALU_SUB, 8'h80, 8'h01, 8'b0000_0000, 8'h7F, 8'b0000_0010);
        // Overflow: 0x7F - 0xFF = 0x80, V=1 (pos - neg -> neg), N=1, C=1
        check("SUB ovf pos", ALU_SUB, 8'h7F, 8'hFF, 8'b0000_0000, 8'h80, 8'b0000_1011);
        // 0x00 - 0x80 = 0x80: V=1, N=1, C=1
        check("SUB 0-0x80 ", ALU_SUB, 8'h00, 8'h80, 8'b0000_0000, 8'h80, 8'b0000_1011);
        // 0x00 - 0x01 = 0xFF: N=1, C=1, no overflow
        check("SUB 0-1    ", ALU_SUB, 8'h00, 8'h01, 8'b0000_0000, 8'hFF, 8'b0000_1001);
        // H unchanged (set and cleared), E/F/I preserved
        check("SUB H keep1", ALU_SUB, 8'h20, 8'h01, 8'b1110_0000, 8'h1F, 8'b1110_0000);
        check("SUB H keep0", ALU_SUB, 8'h20, 8'h01, 8'b1100_0000, 8'h1F, 8'b1100_0000);

        // -------------------- ALU_AND (ANDA) --------------------
        check("AND basic  ", ALU_AND, 8'hF0, 8'h3C, 8'b0000_0000, 8'h30, 8'b0000_0000);
        check("AND zero   ", ALU_AND, 8'hF0, 8'h0F, 8'b0010_0001, 8'h00, 8'b0010_0101);
        check("AND neg    ", ALU_AND, 8'h81, 8'hFF, 8'b0000_0011, 8'h81, 8'b0000_1001);

        // -------------------- ALU_OR (ORA) --------------------
        check("OR basic   ", ALU_OR, 8'hF0, 8'h0F, 8'b0000_0000, 8'hFF, 8'b0000_1000);
        check("OR zero    ", ALU_OR, 8'h00, 8'h00, 8'b0010_0001, 8'h00, 8'b0010_0101);
        check("OR pos     ", ALU_OR, 8'h01, 8'h02, 8'b0000_0010, 8'h03, 8'b0000_0000);

        // -------------------- ALU_INC (INCA) --------------------
        // Normal increment, C = 0 stays 0, C = 1 stays 1
        check("INC basic  ", ALU_INC, 8'h05, 8'h00, 8'b0000_0000, 8'h06, 8'b0000_0000);
        check("INC C=1 kept", ALU_INC, 8'h05, 8'h00, 8'b0000_0001, 8'h06, 8'b0000_0001);
        // 0x7F -> 0x80: N=1, V=1, C unchanged
        check("INC 7F C=0 ", ALU_INC, 8'h7F, 8'h00, 8'b0000_0000, 8'h80, 8'b0000_1010);
        check("INC 7F C=1 ", ALU_INC, 8'h7F, 8'h00, 8'b0000_0001, 8'h80, 8'b0000_1011);
        // 0xFF -> 0x00: Z=1, but C MUST NOT be set (stays 0)
        check("INC FF C=0 ", ALU_INC, 8'hFF, 8'h00, 8'b0000_0000, 8'h00, 8'b0000_0100);
        // 0xFF -> 0x00 with C=1: C must stay 1
        check("INC FF C=1 ", ALU_INC, 8'hFF, 8'h00, 8'b0000_0001, 8'h00, 8'b0000_0101);
        // V cleared when A != 0x7F even if previously set, H preserved
        check("INC V clr  ", ALU_INC, 8'h10, 8'h00, 8'b0010_0010, 8'h11, 8'b0010_0000);

        // -------------------- ALU_CLR (CLRA) --------------------
        // N=0, Z=1, V=0, C=0, H unchanged, E/F/I unchanged
        check("CLR all set", ALU_CLR, 8'hAA, 8'h55, 8'b1111_1111, 8'h00, 8'b1111_0100);
        check("CLR all clr", ALU_CLR, 8'hAA, 8'h55, 8'b0000_0000, 8'h00, 8'b0000_0100);
        check("CLR H keep ", ALU_CLR, 8'h12, 8'h34, 8'b0010_1011, 8'h00, 8'b0010_0100);

        // -------------------- Random regression vs. reference model --------------------
        for (i = 0; i < 2000; i = i + 1) begin
            op_a   = $random;
            op_b   = $random;
            alu_op = $random;
            cc_in  = $random;
            #5;
            exp   = ref_model(alu_op, op_a, op_b, cc_in);
            tests = tests + 1;
            if (alu_result !== exp[7:0] || cc_out !== exp[15:8]) begin
                errors = errors + 1;
                $display("FAIL [random %0d] op=%b a=%h b=%h cc_in=%b | result=%h (exp %h) cc_out=%b (exp %b)",
                         i, alu_op, op_a, op_b, cc_in,
                         alu_result, exp[7:0], cc_out, exp[15:8]);
            end
        end

        // -------------------- Summary --------------------
        $display("=== Done: %0d checks, %0d errors ===", tests, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED");
        $stop;
    end

endmodule