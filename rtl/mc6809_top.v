module mc6809_top (
    input  wire        clk,
    input  wire        rst,
    output wire [7:0]  dbg_a,
    output wire [7:0]  dbg_b,
    output wire [15:0] dbg_x,
    output wire [15:0] dbg_y,
    output wire [15:0] dbg_u,
    output wire [15:0] dbg_s,
    output wire [15:0] dbg_pc,
    output wire [7:0]  dbg_dp,
    output wire [7:0]  dbg_cc,
    output wire [7:0]  dbg_ir
);

    wire        mem_we;
    wire [15:0] mem_addr;
    wire [7:0]  mem_data_in;
    wire [7:0]  mem_data_out;

    wire        ir_load;
    wire        b1_load;
    wire        b2_load;
    wire        temp_hi_load;
    wire [1:0]  addr_sel;
    wire [2:0]  addr_mode;
    wire        is_16bit;
    wire        op_a_sel;

    wire [7:0]  ir;
    wire [7:0]  byte1;
    wire [7:0]  byte2;
    wire [7:0]  dec_postbyte;
    wire [7:0]  tfr_postbyte;

    wire [7:0]  reg_a;
    wire [7:0]  reg_b;
    wire [15:0] reg_x;
    wire [15:0] reg_y;
    wire [15:0] reg_u;
    wire [15:0] reg_s;
    wire [15:0] reg_pc;
    wire [7:0]  reg_dp;
    wire [7:0]  reg_cc;

    wire [2:0]  alu_op;
    wire [7:0]  op_a;
    wire [7:0]  op_b;
    wire [7:0]  alu_result;
    wire [7:0]  alu_cc_out;

    wire [15:0] ea_out;
    wire [15:0] pc_new;

    wire [7:0]  data_in_8;
    wire [15:0] data_in_16;
    wire [7:0]  cc_to_rf;

    wire [1:0]  reg_dst;
    wire [1:0]  instr_bytes;
    wire        mem_read;
    wire        mem_write;
    wire        reg_write_en;
    wire        tfr_en;
    wire        branch_taken;

    wire        rf_we;
    wire        cc_we;
    wire        pc_inc;
    wire        pc_load_en;

    assign dec_postbyte = b1_load ? mem_data_out : byte1;

    assign dbg_a  = reg_a;
    assign dbg_b  = reg_b;
    assign dbg_x  = reg_x;
    assign dbg_y  = reg_y;
    assign dbg_u  = reg_u;
    assign dbg_s  = reg_s;
    assign dbg_pc = reg_pc;
    assign dbg_dp = reg_dp;
    assign dbg_cc = reg_cc;
    assign dbg_ir = ir;

    ram_rom u_mem (
        .clk          (clk),
        .mem_we       (mem_we),
        .mem_addr     (mem_addr),
        .mem_data_in  (mem_data_in),
        .mem_data_out (mem_data_out)
    );

    datapath u_dp (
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

    decoder u_dec (
        .opcode       (ir),
        .postbyte     (dec_postbyte),
        .cc           (reg_cc),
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

    control_fsm u_fsm (
        .clk          (clk),
        .rst          (rst),
        .instr_bytes  (instr_bytes),
        .addr_mode    (addr_mode),
        .mem_read     (mem_read),
        .mem_write    (mem_write),
        .is_16bit     (is_16bit),
        .reg_write_en (reg_write_en),
        .tfr_en       (tfr_en),
        .branch_taken (branch_taken),
        .ir_load      (ir_load),
        .b1_load      (b1_load),
        .b2_load      (b2_load),
        .pc_inc       (pc_inc),
        .pc_load_en   (pc_load_en),
        .addr_sel     (addr_sel),
        .mem_we       (mem_we),
        .rf_we        (rf_we),
        .cc_we        (cc_we),
        .temp_hi_load (temp_hi_load)
    );

    reg_file u_rf (
        .clk          (clk),
        .rst          (rst),
        .rf_we        (rf_we),
        .reg_dst      (reg_dst),
        .data_in_8    (data_in_8),
        .data_in_16   (data_in_16),
        .cc_in        (cc_to_rf),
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

    alu u_alu (
        .op_a       (op_a),
        .op_b       (op_b),
        .alu_op     (alu_op),
        .cc_in      (reg_cc),
        .alu_result (alu_result),
        .cc_out     (alu_cc_out)
    );

    ea_unit u_ea (
        .addr_mode (addr_mode),
        .pc_val    (reg_pc),
        .dp_val    (reg_dp),
        .x_val     (reg_x),
        .byte1     (byte1),
        .byte2     (byte2),
        .ea_out    (ea_out)
    );

endmodule