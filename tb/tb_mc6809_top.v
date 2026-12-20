`timescale 1ns/1ps

module tb_mc6809_top;

    reg         clk;
    reg         rst;
    wire [7:0]  dbg_a;
    wire [7:0]  dbg_b;
    wire [15:0] dbg_x;
    wire [15:0] dbg_y;
    wire [15:0] dbg_u;
    wire [15:0] dbg_s;
    wire [15:0] dbg_pc;
    wire [7:0]  dbg_dp;
    wire [7:0]  dbg_cc;
    wire [7:0]  dbg_ir;

    integer errors;
    integer passed;

    mc6809_top uut (
        .clk    (clk),
        .rst    (rst),
        .dbg_a  (dbg_a),
        .dbg_b  (dbg_b),
        .dbg_x  (dbg_x),
        .dbg_y  (dbg_y),
        .dbg_u  (dbg_u),
        .dbg_s  (dbg_s),
        .dbg_pc (dbg_pc),
        .dbg_dp (dbg_dp),
        .dbg_cc (dbg_cc),
        .dbg_ir (dbg_ir)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    task step_instruction;
        input [255:0] label;
        integer cyc;
        begin
            cyc = 0;
            @(posedge clk);
            #1;
            while (uut.u_fsm.state != 3'd0 && cyc < 20) begin
                @(posedge clk);
                #1;
                cyc = cyc + 1;
            end
            if (cyc >= 20) begin
                $display("[FAIL] %0s | TIMEOUT (FSM state=%0d) | Suspect: control_fsm / decoder", label, uut.u_fsm.state);
                errors = errors + 1;
            end
        end
    endtask

    task check_state;
        input [255:0] label;
        input [7:0]   exp_op;
        input [15:0]  exp_pc;
        input [7:0]   exp_a;
        input [7:0]   exp_b;
        input [15:0]  exp_x;
        input [7:0]   exp_dp;
        input [7:0]   exp_cc;
        input [255:0] data_suspect;
        reg           ok;
        begin
            ok = 1'b1;
            if (dbg_ir !== exp_op) begin
                $display("[FAIL] %0s | IR got=%h exp=%h | Suspect: ram_rom / datapath / control_fsm", label, dbg_ir, exp_op);
                ok = 1'b0;
            end
            if (dbg_pc !== exp_pc) begin
                $display("[FAIL] %0s | PC got=%h exp=%h | Suspect: decoder / control_fsm / ea_unit / reg_file", label, dbg_pc, exp_pc);
                ok = 1'b0;
            end
            if (dbg_a !== exp_a) begin
                $display("[FAIL] %0s | A got=%h exp=%h | Suspect: %0s", label, dbg_a, exp_a, data_suspect);
                ok = 1'b0;
            end
            if (dbg_b !== exp_b) begin
                $display("[FAIL] %0s | B got=%h exp=%h | Suspect: %0s", label, dbg_b, exp_b, data_suspect);
                ok = 1'b0;
            end
            if (dbg_x !== exp_x) begin
                $display("[FAIL] %0s | X got=%h exp=%h | Suspect: %0s", label, dbg_x, exp_x, data_suspect);
                ok = 1'b0;
            end
            if (dbg_dp !== exp_dp) begin
                $display("[FAIL] %0s | DP got=%h exp=%h | Suspect: reg_file / datapath / decoder", label, dbg_dp, exp_dp);
                ok = 1'b0;
            end
            if (dbg_cc !== exp_cc) begin
                $display("[FAIL] %0s | CC got=%h exp=%h | Suspect: alu / decoder / control_fsm / reg_file", label, dbg_cc, exp_cc);
                ok = 1'b0;
            end

            if (ok) begin
                $display("[PASS] %0s | PC=%h A=%h B=%h X=%h DP=%h CC=%h", label, dbg_pc, dbg_a, dbg_b, dbg_x, dbg_dp, dbg_cc);
                passed = passed + 1;
            end else begin
                errors = errors + 1;
            end
        end
    endtask

    task check_mem;
        input [255:0] label;
        input [15:0]  addr;
        input [7:0]   exp_val;
        input [255:0] suspect;
        begin
            if (uut.u_mem.mem[addr] !== exp_val) begin
                $display("[FAIL] %0s | MEM[%h] got=%h exp=%h | Suspect: %0s", label, addr, uut.u_mem.mem[addr], exp_val, suspect);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s | MEM[%h]=%h", label, addr, uut.u_mem.mem[addr]);
                passed = passed + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        passed = 0;
        rst    = 1'b1;

        #2;
        uut.u_mem.mem[16'h0000] = 8'hC6;
        uut.u_mem.mem[16'h0001] = 8'h7F;

        uut.u_mem.mem[16'h0002] = 8'h5C;

        uut.u_mem.mem[16'h0003] = 8'h5D;

        uut.u_mem.mem[16'h0004] = 8'h12;

        uut.u_mem.mem[16'h0005] = 8'h5F;

        uut.u_mem.mem[16'h0006] = 8'hC6;
        uut.u_mem.mem[16'h0007] = 8'h25;

        uut.u_mem.mem[16'h0008] = 8'hCB;
        uut.u_mem.mem[16'h0009] = 8'h1B;

        uut.u_mem.mem[16'h000A] = 8'hC0;
        uut.u_mem.mem[16'h000B] = 8'h50;

        uut.u_mem.mem[16'h000C] = 8'hC4;
        uut.u_mem.mem[16'h000D] = 8'h0F;

        uut.u_mem.mem[16'h000E] = 8'hCA;
        uut.u_mem.mem[16'h000F] = 8'hA5;

        uut.u_mem.mem[16'h0010] = 8'hC5;
        uut.u_mem.mem[16'h0011] = 8'h0F;

        uut.u_mem.mem[16'h0012] = 8'hC1;
        uut.u_mem.mem[16'h0013] = 8'hA5;

        uut.u_mem.mem[16'h0014] = 8'h86;
        uut.u_mem.mem[16'h0015] = 8'hF0;

        uut.u_mem.mem[16'h0016] = 8'h85;
        uut.u_mem.mem[16'h0017] = 8'h0F;

        uut.u_mem.mem[16'h0018] = 8'h4D;

        uut.u_mem.mem[16'h0019] = 8'h4F;

        uut.u_mem.mem[16'h001A] = 8'h4C;

        uut.u_mem.mem[16'h001B] = 8'h8B;
        uut.u_mem.mem[16'h001C] = 8'h09;

        uut.u_mem.mem[16'h001D] = 8'h80;
        uut.u_mem.mem[16'h001E] = 8'h04;

        uut.u_mem.mem[16'h001F] = 8'h84;
        uut.u_mem.mem[16'h0020] = 8'h07;

        uut.u_mem.mem[16'h0021] = 8'h8A;
        uut.u_mem.mem[16'h0022] = 8'h30;

        uut.u_mem.mem[16'h0023] = 8'hB7;
        uut.u_mem.mem[16'h0024] = 8'h02;
        uut.u_mem.mem[16'h0025] = 8'h00;

        uut.u_mem.mem[16'h0026] = 8'hF7;
        uut.u_mem.mem[16'h0027] = 8'h02;
        uut.u_mem.mem[16'h0028] = 8'h01;

        uut.u_mem.mem[16'h0029] = 8'h8E;
        uut.u_mem.mem[16'h002A] = 8'h02;
        uut.u_mem.mem[16'h002B] = 8'h00;

        uut.u_mem.mem[16'h002C] = 8'hEB;
        uut.u_mem.mem[16'h002D] = 8'h88;
        uut.u_mem.mem[16'h002E] = 8'h10;

        uut.u_mem.mem[16'h002F] = 8'hBE;
        uut.u_mem.mem[16'h0030] = 8'h02;
        uut.u_mem.mem[16'h0031] = 8'h00;

        uut.u_mem.mem[16'h0032] = 8'h1F;
        uut.u_mem.mem[16'h0033] = 8'h8B;

        uut.u_mem.mem[16'h0034] = 8'hD0;
        uut.u_mem.mem[16'h0035] = 8'h05;

        uut.u_mem.mem[16'h0036] = 8'h21;
        uut.u_mem.mem[16'h0037] = 8'h04;

        uut.u_mem.mem[16'h0038] = 8'h2B;
        uut.u_mem.mem[16'h0039] = 8'h02;
        uut.u_mem.mem[16'h003A] = 8'h4F;
        uut.u_mem.mem[16'h003B] = 8'h4F;

        uut.u_mem.mem[16'h003C] = 8'h28;
        uut.u_mem.mem[16'h003D] = 8'h02;
        uut.u_mem.mem[16'h003E] = 8'h4F;
        uut.u_mem.mem[16'h003F] = 8'h4F;

        uut.u_mem.mem[16'h0040] = 8'h24;
        uut.u_mem.mem[16'h0041] = 8'h02;
        uut.u_mem.mem[16'h0042] = 8'h4F;
        uut.u_mem.mem[16'h0043] = 8'h4F;

        uut.u_mem.mem[16'h0044] = 8'h22;
        uut.u_mem.mem[16'h0045] = 8'h02;
        uut.u_mem.mem[16'h0046] = 8'h4F;
        uut.u_mem.mem[16'h0047] = 8'h4F;

        uut.u_mem.mem[16'h0048] = 8'h2D;
        uut.u_mem.mem[16'h0049] = 8'h02;
        uut.u_mem.mem[16'h004A] = 8'h4F;
        uut.u_mem.mem[16'h004B] = 8'h4F;

        uut.u_mem.mem[16'h004C] = 8'h2F;
        uut.u_mem.mem[16'h004D] = 8'h02;
        uut.u_mem.mem[16'h004E] = 8'h4F;
        uut.u_mem.mem[16'h004F] = 8'h4F;

        uut.u_mem.mem[16'h0050] = 8'h81;
        uut.u_mem.mem[16'h0051] = 8'h10;

        uut.u_mem.mem[16'h0052] = 8'h2A;
        uut.u_mem.mem[16'h0053] = 8'h02;
        uut.u_mem.mem[16'h0054] = 8'h4F;
        uut.u_mem.mem[16'h0055] = 8'h4F;

        uut.u_mem.mem[16'h0056] = 8'h2C;
        uut.u_mem.mem[16'h0057] = 8'h02;
        uut.u_mem.mem[16'h0058] = 8'h4F;
        uut.u_mem.mem[16'h0059] = 8'h4F;

        uut.u_mem.mem[16'h005A] = 8'h2E;
        uut.u_mem.mem[16'h005B] = 8'h02;
        uut.u_mem.mem[16'h005C] = 8'h4F;
        uut.u_mem.mem[16'h005D] = 8'h4F;

        uut.u_mem.mem[16'h005E] = 8'h81;
        uut.u_mem.mem[16'h005F] = 8'h90;

        uut.u_mem.mem[16'h0060] = 8'h29;
        uut.u_mem.mem[16'h0061] = 8'h02;
        uut.u_mem.mem[16'h0062] = 8'h4F;
        uut.u_mem.mem[16'h0063] = 8'h4F;

        uut.u_mem.mem[16'h0064] = 8'h25;
        uut.u_mem.mem[16'h0065] = 8'h02;
        uut.u_mem.mem[16'h0066] = 8'h4F;
        uut.u_mem.mem[16'h0067] = 8'h4F;

        uut.u_mem.mem[16'h0068] = 8'h23;
        uut.u_mem.mem[16'h0069] = 8'h02;
        uut.u_mem.mem[16'h006A] = 8'h4F;
        uut.u_mem.mem[16'h006B] = 8'h4F;

        uut.u_mem.mem[16'h006C] = 8'h2E;
        uut.u_mem.mem[16'h006D] = 8'h02;
        uut.u_mem.mem[16'h006E] = 8'h4F;
        uut.u_mem.mem[16'h006F] = 8'h4F;

        uut.u_mem.mem[16'h0070] = 8'h81;
        uut.u_mem.mem[16'h0071] = 8'h36;

        uut.u_mem.mem[16'h0072] = 8'h26;
        uut.u_mem.mem[16'h0073] = 8'h02;

        uut.u_mem.mem[16'h0074] = 8'h27;
        uut.u_mem.mem[16'h0075] = 8'h02;
        uut.u_mem.mem[16'h0076] = 8'h4F;
        uut.u_mem.mem[16'h0077] = 8'h4F;

        uut.u_mem.mem[16'h0078] = 8'h20;
        uut.u_mem.mem[16'h0079] = 8'hFC;

        uut.u_mem.mem[16'h0210] = 8'h10;
        uut.u_mem.mem[16'h3605] = 8'h05;

        @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        if (dbg_a !== 8'h00 || dbg_b !== 8'h00 || dbg_x !== 16'h0000 || dbg_pc !== 16'h0000 || dbg_cc !== 8'h00 || dbg_ir !== 8'h00) begin
            $display("[FAIL] RESET | Non-zero register after reset | Suspect: reg_file / datapath / control_fsm");
            errors = errors + 1;
        end else begin
            $display("[PASS] RESET | All registers cleared");
            passed = passed + 1;
        end

        step_instruction("T01 LDB #$7F");
        check_state("T01 LDB #$7F", 8'hC6, 16'h0002, 8'h00, 8'h7F, 16'h0000, 8'h00, 8'h00, "decoder / datapath / reg_file");

        step_instruction("T02 INCB");
        check_state("T02 INCB", 8'h5C, 16'h0003, 8'h00, 8'h80, 16'h0000, 8'h00, 8'h0A, "decoder (op_a_sel) / alu / reg_file");

        step_instruction("T03 TSTB");
        check_state("T03 TSTB", 8'h5D, 16'h0004, 8'h00, 8'h80, 16'h0000, 8'h00, 8'h08, "decoder (TSTB) / alu / control_fsm");

        step_instruction("T04 NOP");
        check_state("T04 NOP", 8'h12, 16'h0005, 8'h00, 8'h80, 16'h0000, 8'h00, 8'h08, "decoder (NOP tfr_en) / control_fsm / reg_file");

        step_instruction("T05 CLRB");
        check_state("T05 CLRB", 8'h5F, 16'h0006, 8'h00, 8'h00, 16'h0000, 8'h00, 8'h04, "decoder (CLRB) / alu / reg_file");

        step_instruction("T06 LDB #$25");
        check_state("T06 LDB #$25", 8'hC6, 16'h0008, 8'h00, 8'h25, 16'h0000, 8'h00, 8'h00, "decoder / datapath / reg_file");

        step_instruction("T07 ADDB #$1B");
        check_state("T07 ADDB #$1B", 8'hCB, 16'h000A, 8'h00, 8'h40, 16'h0000, 8'h00, 8'h20, "decoder (ADDB) / alu / reg_file");

        step_instruction("T08 SUBB #$50");
        check_state("T08 SUBB #$50", 8'hC0, 16'h000C, 8'h00, 8'hF0, 16'h0000, 8'h00, 8'h29, "decoder (SUBB) / alu / reg_file");

        step_instruction("T09 ANDB #$0F");
        check_state("T09 ANDB #$0F", 8'hC4, 16'h000E, 8'h00, 8'h00, 16'h0000, 8'h00, 8'h25, "decoder (ANDB) / alu / reg_file");

        step_instruction("T10 ORB #$A5");
        check_state("T10 ORB #$A5", 8'hCA, 16'h0010, 8'h00, 8'hA5, 16'h0000, 8'h00, 8'h29, "decoder (ORB) / alu / reg_file");

        step_instruction("T11 BITB #$0F");
        check_state("T11 BITB #$0F", 8'hC5, 16'h0012, 8'h00, 8'hA5, 16'h0000, 8'h00, 8'h21, "decoder (BITB) / alu / control_fsm");

        step_instruction("T12 CMPB #$A5");
        check_state("T12 CMPB #$A5", 8'hC1, 16'h0014, 8'h00, 8'hA5, 16'h0000, 8'h00, 8'h24, "decoder (CMPB) / alu / control_fsm");

        step_instruction("T13 LDA #$F0");
        check_state("T13 LDA #$F0", 8'h86, 16'h0016, 8'hF0, 8'hA5, 16'h0000, 8'h00, 8'h28, "decoder / datapath / reg_file");

        step_instruction("T14 BITA #$0F");
        check_state("T14 BITA #$0F", 8'h85, 16'h0018, 8'hF0, 8'hA5, 16'h0000, 8'h00, 8'h24, "decoder (BITA) / alu / control_fsm");

        step_instruction("T15 TSTA");
        check_state("T15 TSTA", 8'h4D, 16'h0019, 8'hF0, 8'hA5, 16'h0000, 8'h00, 8'h28, "decoder (TSTA) / alu / control_fsm");

        step_instruction("T16 CLRA");
        check_state("T16 CLRA", 8'h4F, 16'h001A, 8'h00, 8'hA5, 16'h0000, 8'h00, 8'h24, "decoder / alu / reg_file");

        step_instruction("T17 INCA");
        check_state("T17 INCA", 8'h4C, 16'h001B, 8'h01, 8'hA5, 16'h0000, 8'h00, 8'h20, "decoder / alu / reg_file");

        step_instruction("T18 ADDA #$09");
        check_state("T18 ADDA #$09", 8'h8B, 16'h001D, 8'h0A, 8'hA5, 16'h0000, 8'h00, 8'h00, "decoder / alu / reg_file");

        step_instruction("T19 SUBA #$04");
        check_state("T19 SUBA #$04", 8'h80, 16'h001F, 8'h06, 8'hA5, 16'h0000, 8'h00, 8'h00, "decoder / alu / reg_file");

        step_instruction("T20 ANDA #$07");
        check_state("T20 ANDA #$07", 8'h84, 16'h0021, 8'h06, 8'hA5, 16'h0000, 8'h00, 8'h00, "decoder / alu / reg_file");

        step_instruction("T21 ORA #$30");
        check_state("T21 ORA #$30", 8'h8A, 16'h0023, 8'h36, 8'hA5, 16'h0000, 8'h00, 8'h00, "decoder / alu / reg_file");

        step_instruction("T22 STA $0200");
        check_state("T22 STA $0200", 8'hB7, 16'h0026, 8'h36, 8'hA5, 16'h0000, 8'h00, 8'h00, "decoder / alu / ea_unit / control_fsm");
        check_mem("T22 STA MEM", 16'h0200, 8'h36, "ram_rom / datapath / ea_unit / control_fsm");

        step_instruction("T23 STB $0201");
        check_state("T23 STB $0201", 8'hF7, 16'h0029, 8'h36, 8'hA5, 16'h0000, 8'h00, 8'h08, "decoder / datapath / alu / control_fsm");
        check_mem("T23 STB MEM", 16'h0201, 8'hA5, "ram_rom / datapath / ea_unit / control_fsm");

        step_instruction("T24 LDX #$0200");
        check_state("T24 LDX #$0200", 8'h8E, 16'h002C, 8'h36, 8'hA5, 16'h0200, 8'h00, 8'h00, "decoder / datapath / reg_file");

        step_instruction("T25 ADDB 16,X");
        check_state("T25 ADDB 16,X", 8'hEB, 16'h002F, 8'h36, 8'hB5, 16'h0200, 8'h00, 8'h08, "decoder (ADDB IDX) / ea_unit / datapath / alu");

        step_instruction("T26 LDX $0200");
        check_state("T26 LDX $0200", 8'hBE, 16'h0032, 8'h36, 8'hB5, 16'h36A5, 8'h00, 8'h00, "datapath / control_fsm / ea_unit / reg_file");

        step_instruction("T27 TFR A,DP");
        check_state("T27 TFR A,DP", 8'h1F, 16'h0034, 8'h36, 8'hB5, 16'h36A5, 8'h36, 8'h00, "reg_file (TFR) / datapath / decoder");

        step_instruction("T28 SUBB $05 (DIR)");
        check_state("T28 SUBB $05 (DIR)", 8'hD0, 16'h0036, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (SUBB DIR) / ea_unit / alu / reg_file");

        step_instruction("T29 BRN (never)");
        check_state("T29 BRN (never)", 8'h21, 16'h0038, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BRN) / control_fsm");

        step_instruction("T30 BMI +2");
        check_state("T30 BMI +2", 8'h2B, 16'h003C, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BMI) / ea_unit / control_fsm");

        step_instruction("T31 BVC +2");
        check_state("T31 BVC +2", 8'h28, 16'h0040, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BVC) / ea_unit / control_fsm");

        step_instruction("T32 BCC +2");
        check_state("T32 BCC +2", 8'h24, 16'h0044, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BCC) / ea_unit / control_fsm");

        step_instruction("T33 BHI +2");
        check_state("T33 BHI +2", 8'h22, 16'h0048, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BHI) / ea_unit / control_fsm");

        step_instruction("T34 BLT +2");
        check_state("T34 BLT +2", 8'h2D, 16'h004C, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BLT) / ea_unit / control_fsm");

        step_instruction("T35 BLE +2");
        check_state("T35 BLE +2", 8'h2F, 16'h0050, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h08, "decoder (BLE) / ea_unit / control_fsm");

        step_instruction("T36 CMPA #$10");
        check_state("T36 CMPA #$10", 8'h81, 16'h0052, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h00, "decoder / alu / control_fsm");

        step_instruction("T37 BPL +2");
        check_state("T37 BPL +2", 8'h2A, 16'h0056, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h00, "decoder (BPL) / ea_unit / control_fsm");

        step_instruction("T38 BGE +2");
        check_state("T38 BGE +2", 8'h2C, 16'h005A, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h00, "decoder (BGE) / ea_unit / control_fsm");

        step_instruction("T39 BGT +2");
        check_state("T39 BGT +2", 8'h2E, 16'h005E, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h00, "decoder (BGT) / ea_unit / control_fsm");

        step_instruction("T40 CMPA #$90");
        check_state("T40 CMPA #$90", 8'h81, 16'h0060, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h0B, "alu (signed V/C) / decoder / control_fsm");

        step_instruction("T41 BVS +2");
        check_state("T41 BVS +2", 8'h29, 16'h0064, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h0B, "decoder (BVS) / ea_unit / control_fsm");

        step_instruction("T42 BCS +2");
        check_state("T42 BCS +2", 8'h25, 16'h0068, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h0B, "decoder (BCS) / ea_unit / control_fsm");

        step_instruction("T43 BLS +2");
        check_state("T43 BLS +2", 8'h23, 16'h006C, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h0B, "decoder (BLS) / ea_unit / control_fsm");

        step_instruction("T44 BGT +2 (N=V=1)");
        check_state("T44 BGT +2 (N=V=1)", 8'h2E, 16'h0070, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h0B, "decoder (BGT signed) / ea_unit / control_fsm");

        step_instruction("T45 CMPA #$36");
        check_state("T45 CMPA #$36", 8'h81, 16'h0072, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h04, "alu (Z=1) / decoder / control_fsm");

        step_instruction("T46 BNE (not taken)");
        check_state("T46 BNE (not taken)", 8'h26, 16'h0074, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h04, "decoder (BNE) / control_fsm");

        step_instruction("T47 BEQ +2");
        check_state("T47 BEQ +2", 8'h27, 16'h0078, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h04, "decoder (BEQ) / ea_unit / control_fsm");

        step_instruction("T48 BRA -4");
        check_state("T48 BRA -4", 8'h20, 16'h0076, 8'h36, 8'hB0, 16'h36A5, 8'h36, 8'h04, "decoder (BRA) / ea_unit / control_fsm");

        $display("=========================================================");
        if (errors == 0) begin
            $display("ALL %0d FULL-SYSTEM MC6809 (41-INSTR) TESTS PASSED!", passed);
        end else begin
            $display("SYSTEM VERIFICATION FAILED: %0d PASSED, %0d ERRORS!", passed, errors);
        end
        $display("=========================================================");

        $stop;
    end

endmodule