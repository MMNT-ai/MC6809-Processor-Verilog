
module alu (
    input  wire [7:0] op_a,
    input  wire [7:0] op_b,
    input  wire [2:0] alu_op,
    input  wire [7:0] cc_in,
    output reg  [7:0] alu_result,
    output reg  [7:0] cc_out
);

    // ALU operation encodings
    localparam [2:0] ALU_PASS_B = 3'b000;  // LDA, LDB
    localparam [2:0] ALU_PASS_A = 3'b001;  // STA, STB
    localparam [2:0] ALU_ADD    = 3'b010;  // ADDA
    localparam [2:0] ALU_SUB    = 3'b011;  // SUBA, CMPA
    localparam [2:0] ALU_AND    = 3'b100;  // ANDA
    localparam [2:0] ALU_OR     = 3'b101;  // ORA
    localparam [2:0] ALU_INC    = 3'b110;  // INCA
    localparam [2:0] ALU_CLR    = 3'b111;  // CLRA

    // Bit positions inside the condition code register
    localparam integer CC_C = 0;
    localparam integer CC_V = 1;
    localparam integer CC_Z = 2;
    localparam integer CC_N = 3;
    localparam integer CC_H = 5;

    // Internal temporaries
    reg [8:0] sum9;      // 9-bit result of add (bit 8 = carry out)
    reg [8:0] diff9;     // 9-bit result of subtract (bit 8 = borrow)
    reg [4:0] half_sum;  // 5-bit sum of the low nibbles (bit 4 = half carry)
    reg       n_f, z_f, v_f, c_f, h_f;

    always @(*) begin
        // Defaults: result is zero, every flag is preserved from cc_in.
        alu_result = 8'h00;
        cc_out     = cc_in;
        sum9       = 9'd0;
        diff9      = 9'd0;
        half_sum   = 5'd0;

        // Start from the current flag values so untouched flags keep their state.
        n_f = cc_in[CC_N];
        z_f = cc_in[CC_Z];
        v_f = cc_in[CC_V];
        c_f = cc_in[CC_C];
        h_f = cc_in[CC_H];

        case (alu_op)

            // LDA/LDB: result = B. N, Z updated, V cleared. H, C unchanged.
            ALU_PASS_B: begin
                alu_result = op_b;
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                v_f = 1'b0;
            end

            // STA/STB: result = A. N, Z updated, V cleared. H, C unchanged.
            ALU_PASS_A: begin
                alu_result = op_a;
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                v_f = 1'b0;
            end

            // ADDA: result = A + B. Updates H, N, Z, V, C.
            ALU_ADD: begin
                sum9       = {1'b0, op_a} + {1'b0, op_b};
                half_sum   = {1'b0, op_a[3:0]} + {1'b0, op_b[3:0]};
                alu_result = sum9[7:0];
                h_f = half_sum[4];                       // carry from bit 3 to bit 4
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                // Signed overflow: operands have equal signs, result sign differs.
                v_f = (op_a[7] == op_b[7]) && (alu_result[7] != op_a[7]);
                c_f = sum9[8];                           // carry out of bit 7
            end

            // SUBA/CMPA: result = A - B. Updates N, Z, V, C. H unchanged.
            ALU_SUB: begin
                diff9      = {1'b0, op_a} - {1'b0, op_b};
                alu_result = diff9[7:0];
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                // Signed overflow: operands have different signs and the
                // result sign differs from the sign of A.
                v_f = (op_a[7] != op_b[7]) && (alu_result[7] != op_a[7]);
                c_f = (op_a < op_b);                     // borrow (unsigned A < B)
            end

            // ANDA: result = A & B. N, Z updated, V cleared. H, C unchanged.
            ALU_AND: begin
                alu_result = op_a & op_b;
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                v_f = 1'b0;
            end

            // ORA: result = A | B. N, Z updated, V cleared. H, C unchanged.
            ALU_OR: begin
                alu_result = op_a | op_b;
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                v_f = 1'b0;
            end

            // INCA: result = A + 1. N, Z, V updated. C MUST stay unchanged (6809 rule).
            ALU_INC: begin
                alu_result = op_a + 8'd1;
                n_f = alu_result[7];
                z_f = (alu_result == 8'h00);
                v_f = (op_a == 8'h7F);                   // 0x7F -> 0x80 is signed overflow
                // c_f intentionally left at cc_in[C]
            end

            // CLRA: result = 0. N=0, Z=1, V=0, C=0. H unchanged.
            ALU_CLR: begin
                alu_result = 8'h00;
                n_f = 1'b0;
                z_f = 1'b1;
                v_f = 1'b0;
                c_f = 1'b0;
            end

            default: begin
                alu_result = 8'h00;                      // unreachable: all 8 codes covered
            end
        endcase

        // Assemble cc_out: E, F, I always come straight from cc_in.
        cc_out = {cc_in[7], cc_in[6], h_f, cc_in[4], n_f, z_f, v_f, c_f};
    end

endmodule