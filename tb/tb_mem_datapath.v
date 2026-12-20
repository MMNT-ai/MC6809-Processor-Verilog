`timescale 1ns/1ps

module tb_mem_datapath;

    reg         clk;
    reg         rst;
    reg         mem_we;
    reg         ir_load;
    reg         b1_load;
    reg         b2_load;
    reg         temp_hi_load;
    reg  [1:0]  addr_sel;
    reg  [2:0]  addr_mode;
    reg         is_16bit;
    reg         op_a_sel;
    reg  [7:0]  reg_a;
    reg  [7:0]  reg_b;
    reg  [15:0] reg_pc;
    reg  [7:0]  reg_cc;
    reg  [7:0]  alu_result;
    reg  [7:0]  alu_cc_out;
    reg  [15:0] ea_out;

    wire [7:0]  mem_data_out;
    wire [7:0]  ir;
    wire [7:0]  byte1;
    wire [7:0]  byte2;
    wire [7:0]  tfr_postbyte;
    wire [7:0]  op_a;
    wire [7:0]  op_b;
    wire [7:0]  data_in_8;
    wire [15:0] data_in_16;
    wire [7:0]  cc_to_rf;
    wire [15:0] pc_new;
    wire [15:0] mem_addr;
    wire [7:0]  mem_data_in;

    integer errors;

    ram_rom uut_mem (
        .clk          (clk),
        .mem_we       (mem_we),
        .mem_addr     (mem_addr),
        .mem_data_in  (mem_data_in),
        .mem_data_out (mem_data_out)
    );

    datapath uut_dp (
        .clk          (clk),
        .rst          (rst),
        .ir_load      (ir_load),
        .b1_load      (b1_load),
        .b2_load      (b2_load),
        .temp_hi_load (temp_hi_load),
        .addr_sel     (addr_sel),
        .addr_mode    (addr_mode),
        .is_16bit     (is_16bit),
        .op_a_sel     (op_a_sel),
        .reg_a        (reg_a),
        .reg_b        (reg_b),
        .reg_pc       (reg_pc),
        .reg_cc       (reg_cc),
        .alu_result   (alu_result),
        .alu_cc_out   (alu_cc_out),
        .ea_out       (ea_out),
        .mem_data_out (mem_data_out),
        .ir           (ir),
        .byte1        (byte1),
        .byte2        (byte2),
        .tfr_postbyte (tfr_postbyte),
        .op_a         (op_a),
        .op_b         (op_b),
        .data_in_8    (data_in_8),
        .data_in_16   (data_in_16),
        .cc_to_rf     (cc_to_rf),
        .pc_new       (pc_new),
        .mem_addr     (mem_addr),
        .mem_data_in  (mem_data_in)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        errors       = 0;
        rst          = 1'b1;
        mem_we       = 1'b0;
        ir_load      = 1'b0;
        b1_load      = 1'b0;
        b2_load      = 1'b0;
        temp_hi_load = 1'b0;
        addr_sel     = 2'b00;
        addr_mode    = 3'b000;
        is_16bit     = 1'b0;
        op_a_sel     = 1'b0;
        reg_a        = 8'h12;
        reg_b        = 8'h34;
        reg_pc       = 16'h0000;
        reg_cc       = 8'b1111_0111;
        alu_result   = 8'h00;
        alu_cc_out   = 8'h00;
        ea_out       = 16'h0000;

        #2;
        uut_mem.mem[16'h0000] = 8'hBE;
        uut_mem.mem[16'h0001] = 8'h01;
        uut_mem.mem[16'h0002] = 8'h00;
        uut_mem.mem[16'h0003] = 8'h4C;
        uut_mem.mem[16'h0100] = 8'hAB;
        uut_mem.mem[16'h0101] = 8'hCD;

        @(negedge clk);
        rst = 1'b0;

        if (ir !== 8'h00 || byte1 !== 8'h00 || byte2 !== 8'h00) begin
            $display("ERROR: Reset failed");
            errors = errors + 1;
        end

        addr_sel = 2'b00;
        reg_pc   = 16'h0000;
        ir_load  = 1'b1;
        @(negedge clk);
        ir_load  = 1'b0;
        if (ir !== 8'hBE) begin
            $display("ERROR: IR fetch failed, got %h", ir);
            errors = errors + 1;
        end

        reg_pc  = 16'h0001;
        b1_load = 1'b1;
        @(negedge clk);
        b1_load = 1'b0;
        if (byte1 !== 8'h01 || tfr_postbyte !== 8'h01) begin
            $display("ERROR: Byte1 fetch failed, got %h", byte1);
            errors = errors + 1;
        end

        reg_pc  = 16'h0002;
        b2_load = 1'b1;
        @(negedge clk);
        b2_load = 1'b0;
        if (byte2 !== 8'h00) begin
            $display("ERROR: Byte2 fetch failed, got %h", byte2);
            errors = errors + 1;
        end

        op_a_sel  = 1'b0;
        addr_mode = 3'b001;
        #1;
        if (op_a !== 8'h12 || op_b !== 8'h01) begin
            $display("ERROR: Immediate Mux A/B failed");
            errors = errors + 1;
        end

        op_a_sel  = 1'b1;
        addr_mode = 3'b011;
        addr_sel  = 2'b01;
        ea_out    = 16'h0100;
        #1;
        if (op_a !== 8'h34 || op_b !== 8'hAB) begin
            $display("ERROR: Memory Mux A/B failed");
            errors = errors + 1;
        end

        alu_result = 8'h77;
        ea_out     = 16'h0200;
        addr_sel   = 2'b01;
        mem_we     = 1'b1;
        @(negedge clk);
        mem_we     = 1'b0;
        #1;
        if (mem_data_out !== 8'h77) begin
            $display("ERROR: Memory write/read failed, got %h", mem_data_out);
            errors = errors + 1;
        end

        ea_out       = 16'h0100;
        addr_sel     = 2'b01;
        temp_hi_load = 1'b1;
        @(negedge clk);
        temp_hi_load = 1'b0;

        addr_sel  = 2'b10;
        addr_mode = 3'b011;
        is_16bit  = 1'b1;
        reg_cc    = 8'b1111_0111;
        #1;
        if (data_in_16 !== 16'hABCD || pc_new !== 16'h0100 || cc_to_rf !== 8'b1111_1001) begin
            $display("ERROR: 16-bit Big-Endian LDX failed, data_in_16=%h, cc=%b", data_in_16, cc_to_rf);
            errors = errors + 1;
        end

        addr_sel = 2'b00;
        reg_pc   = 16'h0003;
        ir_load  = 1'b1;
        @(negedge clk);
        ir_load  = 1'b0;
        if (ir !== 8'h4C || byte1 !== 8'h00 || byte2 !== 8'h00) begin
            $display("ERROR: Auto-clear of byte1/byte2 on ir_load failed");
            errors = errors + 1;
        end

        addr_mode = 3'b001;
        is_16bit  = 1'b1;
        reg_cc    = 8'b0000_1010;
        #1;
        if (data_in_16 !== 16'h0000 || cc_to_rf !== 8'b0000_0100) begin
            $display("ERROR: 16-bit Zero flag check failed, cc=%b", cc_to_rf);
            errors = errors + 1;
        end

        is_16bit   = 1'b0;
        alu_result = 8'h5A;
        alu_cc_out = 8'b0000_0001;
        #1;
        if (data_in_8 !== 8'h5A || cc_to_rf !== 8'b0000_0001) begin
            $display("ERROR: 8-bit ALU pass-through failed");
            errors = errors + 1;
        end

        if (errors == 0) begin
            $display("==========================================");
            $display("ALL MEMORY & DATAPATH TESTS PASSED!");
            $display("==========================================");
        end else begin
            $display("==========================================");
            $display("TESTS FAILED WITH %0d ERRORS!", errors);
            $display("==========================================");
        end

        $stop;
    end

endmodule