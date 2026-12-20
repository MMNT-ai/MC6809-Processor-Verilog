module control_fsm (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] instr_bytes,   // total instruction length (1..3)
    input  wire [2:0] addr_mode,     // 000=INH 001=IMM 010=DIR 011=EXT 100=IDX 101=REL
    input  wire       mem_read,
    input  wire       mem_write,
    input  wire       is_16bit,      // 16-bit load (LDX)
    input  wire       reg_write_en,
    input  wire       tfr_en,
    input  wire       branch_taken,
    output reg        ir_load,
    output reg        b1_load,
    output reg        b2_load,
    output reg        pc_inc,
    output reg        pc_load_en,
    output reg  [1:0] addr_sel,      // 00=PC, 01=EA, 10=EA+1
    output reg        mem_we,
    output reg        rf_we,
    output reg        cc_we,
    output reg        temp_hi_load
);

    // ---------------- State encoding ----------------
    localparam [2:0] S_FETCH_OP  = 3'd0,
                     S_DECODE    = 3'd1,
                     S_FETCH_B1  = 3'd2,
                     S_FETCH_B2  = 3'd3,
                     S_EXECUTE   = 3'd4,
                     S_MEM_BYTE2 = 3'd5,
                     S_WRITEBACK = 3'd6;

    // ---------------- Address-mode encoding ----------------
    localparam [2:0] M_REL = 3'b101;

    // ---------------- addr_sel encoding ----------------
    localparam [1:0] A_PC    = 2'b00,
                     A_EA    = 2'b01,
                     A_EA_P1 = 2'b10;

    reg [2:0] state, next_state;

    // ---------------- State register (sync reset) ----------------
    always @(posedge clk) begin
        if (rst)
            state <= S_FETCH_OP;
        else
            state <= next_state;
    end

    // ---------------- Next-state logic ----------------
    always @(*) begin
        next_state = S_FETCH_OP;               // safe default (also covers illegal state 7)
        case (state)
            S_FETCH_OP:  next_state = S_DECODE;

            // One idle cycle lets the decoder outputs settle after IR is loaded.
            S_DECODE:    next_state = (instr_bytes == 2'd1) ? S_EXECUTE : S_FETCH_B1;

            S_FETCH_B1:  next_state = (instr_bytes == 2'd3) ? S_FETCH_B2 : S_EXECUTE;

            S_FETCH_B2:  next_state = S_EXECUTE;

            S_EXECUTE: begin
                if (addr_mode == M_REL)
                    next_state = S_FETCH_OP;               // branch
                else if (mem_write)
                    next_state = S_FETCH_OP;               // store
                else if (mem_read)
                    next_state = is_16bit ? S_MEM_BYTE2    // LDX from memory
                                          : S_WRITEBACK;   // 8-bit load
                else
                    next_state = S_FETCH_OP;               // INH / IMM / TFR
            end

            S_MEM_BYTE2: next_state = S_FETCH_OP;
            S_WRITEBACK: next_state = S_FETCH_OP;
            default:     next_state = S_FETCH_OP;
        endcase
    end

    // ---------------- Output logic ----------------
    always @(*) begin
        // Default: everything inactive, address bus points at PC
        ir_load      = 1'b0;
        b1_load      = 1'b0;
        b2_load      = 1'b0;
        pc_inc       = 1'b0;
        pc_load_en   = 1'b0;
        addr_sel     = A_PC;
        mem_we       = 1'b0;
        rf_we        = 1'b0;
        cc_we        = 1'b0;
        temp_hi_load = 1'b0;

        case (state)
            S_FETCH_OP: begin
                addr_sel = A_PC;
                ir_load  = 1'b1;
                pc_inc   = 1'b1;
            end

            S_DECODE: begin
                // Idle: wait for decoder outputs to settle
            end

            S_FETCH_B1: begin
                addr_sel = A_PC;
                b1_load  = 1'b1;
                pc_inc   = 1'b1;
            end

            S_FETCH_B2: begin
                addr_sel = A_PC;
                b2_load  = 1'b1;
                pc_inc   = 1'b1;
            end

            S_EXECUTE: begin
                if (addr_mode == M_REL) begin
                    pc_load_en = branch_taken;             // take branch if condition true
                end else if (mem_write) begin
                    addr_sel = A_EA;
                    mem_we   = 1'b1;
                    cc_we    = 1'b1;
                end else if (mem_read) begin
                    addr_sel = A_EA;
                    if (is_16bit)
                        temp_hi_load = 1'b1;               // latch high byte of LDX
                end else begin                             // INH, IMM, TFR
                    rf_we = reg_write_en;
                    cc_we = ~tfr_en;                       // TFR does not touch CC
                end
            end

            S_MEM_BYTE2: begin
                addr_sel = A_EA_P1;                        // fetch low byte at EA+1
                rf_we    = 1'b1;
                cc_we    = 1'b1;                           // N, Z updated, V=0
            end

            S_WRITEBACK: begin
                addr_sel = A_EA;                           // keep EA so read byte stays valid
                rf_we    = reg_write_en;
                cc_we    = 1'b1;
            end

            default: begin end
        endcase
    end

endmodule