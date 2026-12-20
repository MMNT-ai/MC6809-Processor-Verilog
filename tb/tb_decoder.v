`timescale 1ns/1ps

module tb_decoder;

    reg  [7:0] opcode;
    reg  [7:0] postbyte;
    reg  [7:0] cc;

    wire [2:0] alu_op;
    wire [2:0] addr_mode;
    wire [1:0] instr_bytes;
    wire       mem_read;
    wire       mem_write;
    wire       is_16bit;
    wire [1:0] reg_dst;
    wire       reg_write_en;
    wire       tfr_en;
    wire       branch_taken;
    wire       op_a_sel;

    integer passed;
    integer errors;

    decoder uut (
        .opcode       (opcode),
        .postbyte     (postbyte),
        .cc           (cc),
        .alu_op       (alu_op),
        .addr_mode    (addr_mode),
        .instr_bytes  (instr_bytes),
        .mem_read     (mem_read),
        .mem_write    (mem_write),
        .is_16bit     (is_16bit),
        .reg_dst      (reg_dst),
        .reg_write_en (reg_write_en),
        .tfr_en       (tfr_en),
        .branch_taken (branch_taken),
        .op_a_sel     (op_a_sel)
    );

    task check_dec;
        input [255:0] label;
        input [7:0]   in_op;
        input [7:0]   in_pb;
        input [7:0]   in_cc;
        input [2:0]   exp_alu;
        input [2:0]   exp_mode;
        input [1:0]   exp_bytes;
        input         exp_mrd;
        input         exp_mwr;
        input         exp_16;
        input [1:0]   exp_dst;
        input         exp_rwe;
        input         exp_tfr;
        input         exp_br;
        input         exp_opasel;
        begin
            opcode   = in_op;
            postbyte = in_pb;
            cc       = in_cc;
            #1;
            if (alu_op       !== exp_alu   ||
                addr_mode    !== exp_mode  ||
                instr_bytes  !== exp_bytes ||
                mem_read     !== exp_mrd   ||
                mem_write    !== exp_mwr   ||
                is_16bit     !== exp_16    ||
                reg_dst      !== exp_dst   ||
                reg_write_en !== exp_rwe   ||
                tfr_en       !== exp_tfr   ||
                branch_taken !== exp_br    ||
                op_a_sel     !== exp_opasel) begin
                $display("[FAIL] %0s (op=%h pb=%h cc=%h) | got: alu=%b mode=%b bytes=%d mrd=%b mwr=%b is16=%b dst=%b rwe=%b tfr=%b br=%b opa=%b",
                         label, in_op, in_pb, in_cc,
                         alu_op, addr_mode, instr_bytes, mem_read, mem_write, is_16bit, reg_dst, reg_write_en, tfr_en, branch_taken, op_a_sel);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s", label);
                passed = passed + 1;
            end
        end
    endtask

    initial begin
        passed   = 0;
        errors   = 0;
        opcode   = 8'h00;
        postbyte = 8'h00;
        cc       = 8'h00;
        #2;

        check_dec("LDA IMM",          8'h86, 8'h00, 8'h00, 3'b000, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDA DIR",          8'h96, 8'h00, 8'h00, 3'b000, 3'b010, 2'd2, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDA IDX (,X)",     8'hA6, 8'h84, 8'h00, 3'b000, 3'b100, 2'd2, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDA IDX (8-bit)",  8'hA6, 8'h88, 8'h00, 3'b000, 3'b100, 2'd3, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDA EXT",          8'hB6, 8'h00, 8'h00, 3'b000, 3'b011, 2'd3, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);

        check_dec("LDB IMM",          8'hC6, 8'h00, 8'h00, 3'b000, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDB IDX (5-bit)",  8'hE6, 8'h05, 8'h00, 3'b000, 3'b100, 2'd2, 1'b1, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b0);

        check_dec("STA DIR",          8'h97, 8'h00, 8'h00, 3'b001, 3'b010, 2'd2, 1'b0, 1'b1, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("STB EXT",          8'hF7, 8'h00, 8'h00, 3'b001, 3'b011, 2'd3, 1'b0, 1'b1, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b1);

        check_dec("LDX IMM",          8'h8E, 8'h00, 8'h00, 3'b000, 3'b001, 2'd3, 1'b0, 1'b0, 1'b1, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("LDX EXT",          8'hBE, 8'h00, 8'h00, 3'b000, 3'b011, 2'd3, 1'b1, 1'b0, 1'b1, 2'b10, 1'b1, 1'b0, 1'b0, 1'b0);

        check_dec("TFR",              8'h1F, 8'h89, 8'h00, 3'b000, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b1, 1'b1, 1'b0, 1'b0);
        check_dec("NOP",              8'h12, 8'h00, 8'h00, 3'b000, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b1, 1'b0, 1'b0);

        check_dec("ADDA IMM",         8'h8B, 8'h00, 8'h00, 3'b010, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("ADDB IMM",         8'hCB, 8'h00, 8'h00, 3'b010, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);
        check_dec("SUBA DIR",         8'h90, 8'h00, 8'h00, 3'b011, 3'b010, 2'd2, 1'b1, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("SUBB IMM",         8'hC0, 8'h00, 8'h00, 3'b011, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);
        check_dec("ANDA IMM",         8'h84, 8'h00, 8'h00, 3'b100, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("ANDB IMM",         8'hC4, 8'h00, 8'h00, 3'b100, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);
        check_dec("BITA IMM",         8'h85, 8'h00, 8'h00, 3'b100, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("BITB IMM",         8'hC5, 8'h00, 8'h00, 3'b100, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b1);
        check_dec("ORA IMM",          8'h8A, 8'h00, 8'h00, 3'b101, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("ORB IMM",          8'hCA, 8'h00, 8'h00, 3'b101, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);
        check_dec("CMPA IMM",         8'h81, 8'h00, 8'h00, 3'b011, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("CMPB IMM",         8'hC1, 8'h00, 8'h00, 3'b011, 3'b001, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b1);

        check_dec("INCA",             8'h4C, 8'h00, 8'h00, 3'b110, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("INCB",             8'h5C, 8'h00, 8'h00, 3'b110, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);
        check_dec("TSTA",             8'h4D, 8'h00, 8'h00, 3'b001, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("TSTB",             8'h5D, 8'h00, 8'h00, 3'b001, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b1);
        check_dec("CLRA",             8'h4F, 8'h00, 8'h00, 3'b111, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b00, 1'b1, 1'b0, 1'b0, 1'b0);
        check_dec("CLRB",             8'h5F, 8'h00, 8'h00, 3'b111, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b01, 1'b1, 1'b0, 1'b0, 1'b1);

        check_dec("BRA",              8'h20, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BRN",              8'h21, 8'h00, 8'hFF, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("BHI taken",        8'h22, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BHI not taken",    8'h22, 8'h00, 8'h01, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("BLS taken",        8'h23, 8'h00, 8'h04, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BCC taken",        8'h24, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BCS taken",        8'h25, 8'h00, 8'h01, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BNE taken",        8'h26, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BEQ taken",        8'h27, 8'h00, 8'h04, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BVC taken",        8'h28, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BVS taken",        8'h29, 8'h00, 8'h02, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BPL taken",        8'h2A, 8'h00, 8'h00, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BMI taken",        8'h2B, 8'h00, 8'h08, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BGE taken (N=V)",  8'h2C, 8'h00, 8'h0A, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BLT taken (N!=V)", 8'h2D, 8'h00, 8'h08, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BGT taken",        8'h2E, 8'h00, 8'h0A, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);
        check_dec("BGT not (Z=1)",    8'h2E, 8'h00, 8'h0E, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);
        check_dec("BLE taken (Z=1)",  8'h2F, 8'h00, 8'h04, 3'b000, 3'b101, 2'd2, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b1, 1'b0);

        check_dec("UNSUPPORTED",      8'hFF, 8'h00, 8'h00, 3'b000, 3'b000, 2'd1, 1'b0, 1'b0, 1'b0, 2'b11, 1'b0, 1'b0, 1'b0, 1'b0);

        $display("=========================================================");
        if (errors == 0) begin
            $display("ALL %0d DECODER TESTS PASSED!", passed);
        end else begin
            $display("DECODER VERIFICATION FAILED: %0d PASSED, %0d ERRORS!", passed, errors);
        end
        $display("=========================================================");

        $stop;
    end

endmodule