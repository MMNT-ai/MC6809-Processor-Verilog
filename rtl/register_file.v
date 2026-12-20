module reg_file (
    input  wire        clk,
    input  wire        rst,
    input  wire        rf_we,
    input  wire [1:0]  reg_dst,
    input  wire [7:0]  data_in_8,
    input  wire [15:0] data_in_16,
    input  wire [7:0]  cc_in,
    input  wire        cc_we,
    input  wire        pc_inc,
    input  wire        pc_load_en,
    input  wire [15:0] pc_new,
    input  wire        tfr_en,
    input  wire [7:0]  tfr_postbyte,
    output reg  [7:0]  reg_a,
    output reg  [7:0]  reg_b,
    output reg  [15:0] reg_x,
    output reg  [15:0] reg_y,
    output reg  [15:0] reg_u,
    output reg  [15:0] reg_s,
    output reg  [15:0] reg_pc,
    output reg  [7:0]  reg_dp,
    output reg  [7:0]  reg_cc
);

    // ------------------------------------------------------------------------
    // Standard MC6809 TFR/EXG 4-bit Register Encodings
    // Bit [3] distinguishes 16-bit registers (0xxx) from 8-bit registers (1xxx)
    // ------------------------------------------------------------------------
    localparam [3:0] TFR_REG_D  = 4'b0000; // 16-bit Accumulator D = {A, B}
    localparam [3:0] TFR_REG_X  = 4'b0001; // 16-bit Index Register X
    localparam [3:0] TFR_REG_Y  = 4'b0010; // 16-bit Index Register Y
    localparam [3:0] TFR_REG_U  = 4'b0011; // 16-bit User Stack Pointer U
    localparam [3:0] TFR_REG_S  = 4'b0100; // 16-bit Hardware Stack Pointer S
    localparam [3:0] TFR_REG_PC = 4'b0101; // 16-bit Program Counter PC
    localparam [3:0] TFR_REG_A  = 4'b1000; // 8-bit Accumulator A
    localparam [3:0] TFR_REG_B  = 4'b1001; // 8-bit Accumulator B
    localparam [3:0] TFR_REG_CC = 4'b1010; // 8-bit Condition Code {E,F,H,I,N,Z,V,C}
    localparam [3:0] TFR_REG_DP = 4'b1011; // 8-bit Direct Page Register DP

    // Destination register encodings for standard data writes (reg_dst)
    localparam [1:0] DST_REG_A  = 2'b00;
    localparam [1:0] DST_REG_B  = 2'b01;
    localparam [1:0] DST_REG_X  = 2'b10;
    localparam [1:0] DST_NONE   = 2'b11;

    // Extract TFR source (r0) and destination (r1) fields from postbyte
    wire [3:0] tfr_src;
    wire [3:0] tfr_dst;

    assign tfr_src = tfr_postbyte[7:4];
    assign tfr_dst = tfr_postbyte[3:0];

    // Resolved 8-bit and 16-bit source values for TFR transfers
    reg [7:0]  tfr_val_8;
    reg [15:0] tfr_val_16;

    // ------------------------------------------------------------------------
    // Combinational Source Multiplexer & Mixed-Size Rules for TFR (r0 -> r1)
    // - 16 -> 16: Full 16-bit value
    // - 8  -> 8 : Full 8-bit value
    // - 16 -> 8 : Least significant byte (LSB [7:0]) of 16-bit source
    // - 8  -> 16: {8'hFF, src} for A/B; {src, src} for CC/DP
    // ------------------------------------------------------------------------
    always @(*) begin
        tfr_val_8  = 8'hFF;
        tfr_val_16 = 16'hFFFF;

        case (tfr_src)
            TFR_REG_D: begin
                tfr_val_16 = {reg_a, reg_b};
                tfr_val_8  = reg_b; // LSB of D is B
            end
            TFR_REG_X: begin
                tfr_val_16 = reg_x;
                tfr_val_8  = reg_x[7:0];
            end
            TFR_REG_Y: begin
                tfr_val_16 = reg_y;
                tfr_val_8  = reg_y[7:0];
            end
            TFR_REG_U: begin
                tfr_val_16 = reg_u;
                tfr_val_8  = reg_u[7:0];
            end
            TFR_REG_S: begin
                tfr_val_16 = reg_s;
                tfr_val_8  = reg_s[7:0];
            end
            TFR_REG_PC: begin
                tfr_val_16 = reg_pc;
                tfr_val_8  = reg_pc[7:0];
            end
            TFR_REG_A: begin
                tfr_val_8  = reg_a;
                tfr_val_16 = {8'hFF, reg_a};
            end
            TFR_REG_B: begin
                tfr_val_8  = reg_b;
                tfr_val_16 = {8'hFF, reg_b};
            end
            TFR_REG_CC: begin
                tfr_val_8  = reg_cc;
                tfr_val_16 = {reg_cc, reg_cc};
            end
            TFR_REG_DP: begin
                tfr_val_8  = reg_dp;
                tfr_val_16 = {reg_dp, reg_dp};
            end
            default: begin
                // Undefined/non-6809 register codes default to all-ones
                tfr_val_8  = 8'hFF;
                tfr_val_16 = 16'hFFFF;
            end
        endcase
    end

    // ------------------------------------------------------------------------
    // Synchronous Register Update Logic
    // ------------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst) begin
            // Active-high synchronous reset clears all registers to zero
            reg_a  <= 8'h00;
            reg_b  <= 8'h00;
            reg_x  <= 16'h0000;
            reg_y  <= 16'h0000;
            reg_u  <= 16'h0000;
            reg_s  <= 16'h0000;
            reg_pc <= 16'h0000;
            reg_dp <= 8'h00;
            reg_cc <= 8'h00;
        end else begin
            // 1. Program Counter default sequential updates (can be overridden by TFR)
            if (pc_load_en) begin
                reg_pc <= pc_new;
            end else if (pc_inc) begin
                reg_pc <= reg_pc + 16'd1;
            end

            // 2. Condition Code update from ALU/control unit (can be overridden by TFR)
            if (cc_we) begin
                reg_cc <= cc_in;
            end

            // 3. Register File Write Operations (TFR takes priority over reg_dst)
            if (rf_we) begin
                if (tfr_en) begin
                    // Execute TFR r0, r1 (Opcode 8'h1F)
                    case (tfr_dst)
                        TFR_REG_D: begin
                            reg_a <= tfr_val_16[15:8];
                            reg_b <= tfr_val_16[7:0];
                        end
                        TFR_REG_X:  reg_x  <= tfr_val_16;
                        TFR_REG_Y:  reg_y  <= tfr_val_16;
                        TFR_REG_U:  reg_u  <= tfr_val_16;
                        TFR_REG_S:  reg_s  <= tfr_val_16;
                        TFR_REG_PC: reg_pc <= tfr_val_16;
                        TFR_REG_A:  reg_a  <= tfr_val_8;
                        TFR_REG_B:  reg_b  <= tfr_val_8;
                        TFR_REG_CC: reg_cc <= tfr_val_8;
                        TFR_REG_DP: reg_dp <= tfr_val_8;
                        default: ; // Ignore invalid destination register codes
                    endcase
                end else begin
                    // Standard ALU / memory writeback to A, B, or X
                    case (reg_dst)
                        DST_REG_A: reg_a <= data_in_8;
                        DST_REG_B: reg_b <= data_in_8;
                        DST_REG_X: reg_x <= data_in_16;
                        DST_NONE:  ; // No register write
                        default:   ;
                    endcase
                end
            end
        end
    end

endmodule
