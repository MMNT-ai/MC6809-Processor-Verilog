module decoder (
    input  wire [7:0] opcode,
    input  wire [7:0] postbyte,
    input  wire [7:0] cc,
    output reg  [2:0] alu_op,
    output reg  [2:0] addr_mode,
    output reg  [1:0] instr_bytes,
    output reg        mem_read,
    output reg        mem_write,
    output reg        is_16bit,
    output reg  [1:0] reg_dst,
    output reg        reg_write_en,
    output reg        tfr_en,
    output reg        branch_taken,
    output reg        op_a_sel
);

    localparam ALU_PASS_B = 3'b000;
    localparam ALU_PASS_A = 3'b001;
    localparam ALU_ADD    = 3'b010;
    localparam ALU_SUB    = 3'b011;
    localparam ALU_AND    = 3'b100;
    localparam ALU_OR     = 3'b101;
    localparam ALU_INC    = 3'b110;
    localparam ALU_CLR    = 3'b111;

    localparam MODE_INH   = 3'b000;
    localparam MODE_IMM   = 3'b001;
    localparam MODE_DIR   = 3'b010;
    localparam MODE_EXT   = 3'b011;
    localparam MODE_IDX   = 3'b100;
    localparam MODE_REL   = 3'b101;

    localparam REG_A      = 2'b00;
    localparam REG_B      = 2'b01;
    localparam REG_X      = 2'b10;
    localparam REG_NONE   = 2'b11;

    always @(*) begin
        alu_op       = ALU_PASS_B;
        addr_mode    = MODE_INH;
        instr_bytes  = 2'd1;
        mem_read     = 1'b0;
        mem_write    = 1'b0;
        is_16bit     = 1'b0;
        reg_dst      = REG_NONE;
        reg_write_en = 1'b0;
        tfr_en       = 1'b0;
        branch_taken = 1'b0;
        op_a_sel     = 1'b0;

        case (opcode)
            8'h86: begin addr_mode = MODE_IMM; alu_op = ALU_PASS_B; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h96: begin addr_mode = MODE_DIR; alu_op = ALU_PASS_B; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hA6: begin addr_mode = MODE_IDX; alu_op = ALU_PASS_B; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hB6: begin addr_mode = MODE_EXT; alu_op = ALU_PASS_B; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'hC6: begin addr_mode = MODE_IMM; alu_op = ALU_PASS_B; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hD6: begin addr_mode = MODE_DIR; alu_op = ALU_PASS_B; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hE6: begin addr_mode = MODE_IDX; alu_op = ALU_PASS_B; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hF6: begin addr_mode = MODE_EXT; alu_op = ALU_PASS_B; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h97: begin addr_mode = MODE_DIR; alu_op = ALU_PASS_A; op_a_sel = 1'b0; mem_write = 1'b1; reg_dst = REG_NONE; end
            8'hA7: begin addr_mode = MODE_IDX; alu_op = ALU_PASS_A; op_a_sel = 1'b0; mem_write = 1'b1; reg_dst = REG_NONE; end
            8'hB7: begin addr_mode = MODE_EXT; alu_op = ALU_PASS_A; op_a_sel = 1'b0; mem_write = 1'b1; reg_dst = REG_NONE; end

            8'hD7: begin addr_mode = MODE_DIR; alu_op = ALU_PASS_A; op_a_sel = 1'b1; mem_write = 1'b1; reg_dst = REG_NONE; end
            8'hE7: begin addr_mode = MODE_IDX; alu_op = ALU_PASS_A; op_a_sel = 1'b1; mem_write = 1'b1; reg_dst = REG_NONE; end
            8'hF7: begin addr_mode = MODE_EXT; alu_op = ALU_PASS_A; op_a_sel = 1'b1; mem_write = 1'b1; reg_dst = REG_NONE; end

            8'h8E: begin addr_mode = MODE_IMM; is_16bit = 1'b1; reg_dst = REG_X; reg_write_en = 1'b1; end
            8'h9E: begin addr_mode = MODE_DIR; is_16bit = 1'b1; reg_dst = REG_X; reg_write_en = 1'b1; end
            8'hAE: begin addr_mode = MODE_IDX; is_16bit = 1'b1; reg_dst = REG_X; reg_write_en = 1'b1; end
            8'hBE: begin addr_mode = MODE_EXT; is_16bit = 1'b1; reg_dst = REG_X; reg_write_en = 1'b1; end

            8'h1F: begin addr_mode = MODE_IMM; tfr_en = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b1; end
            8'h12: begin addr_mode = MODE_INH; tfr_en = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end

            8'h8B: begin addr_mode = MODE_IMM; alu_op = ALU_ADD; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h9B: begin addr_mode = MODE_DIR; alu_op = ALU_ADD; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hAB: begin addr_mode = MODE_IDX; alu_op = ALU_ADD; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hBB: begin addr_mode = MODE_EXT; alu_op = ALU_ADD; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'hCB: begin addr_mode = MODE_IMM; alu_op = ALU_ADD; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hDB: begin addr_mode = MODE_DIR; alu_op = ALU_ADD; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hEB: begin addr_mode = MODE_IDX; alu_op = ALU_ADD; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hFB: begin addr_mode = MODE_EXT; alu_op = ALU_ADD; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h80: begin addr_mode = MODE_IMM; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h90: begin addr_mode = MODE_DIR; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hA0: begin addr_mode = MODE_IDX; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hB0: begin addr_mode = MODE_EXT; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'hC0: begin addr_mode = MODE_IMM; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hD0: begin addr_mode = MODE_DIR; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hE0: begin addr_mode = MODE_IDX; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hF0: begin addr_mode = MODE_EXT; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h84: begin addr_mode = MODE_IMM; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h94: begin addr_mode = MODE_DIR; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hA4: begin addr_mode = MODE_IDX; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hB4: begin addr_mode = MODE_EXT; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'hC4: begin addr_mode = MODE_IMM; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hD4: begin addr_mode = MODE_DIR; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hE4: begin addr_mode = MODE_IDX; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hF4: begin addr_mode = MODE_EXT; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h85: begin addr_mode = MODE_IMM; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'h95: begin addr_mode = MODE_DIR; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hA5: begin addr_mode = MODE_IDX; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hB5: begin addr_mode = MODE_EXT; alu_op = ALU_AND; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end

            8'hC5: begin addr_mode = MODE_IMM; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hD5: begin addr_mode = MODE_DIR; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hE5: begin addr_mode = MODE_IDX; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hF5: begin addr_mode = MODE_EXT; alu_op = ALU_AND; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end

            8'h8A: begin addr_mode = MODE_IMM; alu_op = ALU_OR; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h9A: begin addr_mode = MODE_DIR; alu_op = ALU_OR; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hAA: begin addr_mode = MODE_IDX; alu_op = ALU_OR; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'hBA: begin addr_mode = MODE_EXT; alu_op = ALU_OR; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'hCA: begin addr_mode = MODE_IMM; alu_op = ALU_OR; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hDA: begin addr_mode = MODE_DIR; alu_op = ALU_OR; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hEA: begin addr_mode = MODE_IDX; alu_op = ALU_OR; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'hFA: begin addr_mode = MODE_EXT; alu_op = ALU_OR; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h81: begin addr_mode = MODE_IMM; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'h91: begin addr_mode = MODE_DIR; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hA1: begin addr_mode = MODE_IDX; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hB1: begin addr_mode = MODE_EXT; alu_op = ALU_SUB; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end

            8'hC1: begin addr_mode = MODE_IMM; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hD1: begin addr_mode = MODE_DIR; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hE1: begin addr_mode = MODE_IDX; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'hF1: begin addr_mode = MODE_EXT; alu_op = ALU_SUB; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end

            8'h4C: begin addr_mode = MODE_INH; alu_op = ALU_INC; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end
            8'h4D: begin addr_mode = MODE_INH; alu_op = ALU_PASS_A; op_a_sel = 1'b0; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'h4F: begin addr_mode = MODE_INH; alu_op = ALU_CLR; op_a_sel = 1'b0; reg_dst = REG_A; reg_write_en = 1'b1; end

            8'h5C: begin addr_mode = MODE_INH; alu_op = ALU_INC; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end
            8'h5D: begin addr_mode = MODE_INH; alu_op = ALU_PASS_A; op_a_sel = 1'b1; reg_dst = REG_NONE; reg_write_en = 1'b0; end
            8'h5F: begin addr_mode = MODE_INH; alu_op = ALU_CLR; op_a_sel = 1'b1; reg_dst = REG_B; reg_write_en = 1'b1; end

            8'h20: begin addr_mode = MODE_REL; branch_taken = 1'b1; end
            8'h21: begin addr_mode = MODE_REL; branch_taken = 1'b0; end
            8'h22: begin addr_mode = MODE_REL; branch_taken = ~(cc[0] | cc[2]); end
            8'h23: begin addr_mode = MODE_REL; branch_taken = (cc[0] | cc[2]); end
            8'h24: begin addr_mode = MODE_REL; branch_taken = ~cc[0]; end
            8'h25: begin addr_mode = MODE_REL; branch_taken = cc[0]; end
            8'h26: begin addr_mode = MODE_REL; branch_taken = ~cc[2]; end
            8'h27: begin addr_mode = MODE_REL; branch_taken = cc[2]; end
            8'h28: begin addr_mode = MODE_REL; branch_taken = ~cc[1]; end
            8'h29: begin addr_mode = MODE_REL; branch_taken = cc[1]; end
            8'h2A: begin addr_mode = MODE_REL; branch_taken = ~cc[3]; end
            8'h2B: begin addr_mode = MODE_REL; branch_taken = cc[3]; end
            8'h2C: begin addr_mode = MODE_REL; branch_taken = ~(cc[3] ^ cc[1]); end
            8'h2D: begin addr_mode = MODE_REL; branch_taken = (cc[3] ^ cc[1]); end
            8'h2E: begin addr_mode = MODE_REL; branch_taken = ~(cc[2] | (cc[3] ^ cc[1])); end
            8'h2F: begin addr_mode = MODE_REL; branch_taken = (cc[2] | (cc[3] ^ cc[1])); end

            default: begin
            end
        endcase

        if ((addr_mode == MODE_DIR || addr_mode == MODE_EXT || addr_mode == MODE_IDX) && !mem_write) begin
            mem_read = 1'b1;
        end else begin
            mem_read = 1'b0;
        end

        case (addr_mode)
            MODE_INH: instr_bytes = 2'd1;
            MODE_IMM: instr_bytes = (opcode == 8'h8E) ? 2'd3 : 2'd2;
            MODE_DIR: instr_bytes = 2'd2;
            MODE_REL: instr_bytes = 2'd2;
            MODE_EXT: instr_bytes = 2'd3;
            MODE_IDX: begin
                if (postbyte[7] == 1'b1 && postbyte[4:0] == 5'b01000)
                    instr_bytes = 2'd3;
                else
                    instr_bytes = 2'd2;
            end
            default:  instr_bytes = 2'd1;
        endcase
    end

endmodule