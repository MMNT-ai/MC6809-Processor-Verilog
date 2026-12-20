module ea_unit (
    input  wire [2:0]  addr_mode,
    input  wire [15:0] pc_val,
    input  wire [7:0]  dp_val,
    input  wire [15:0] x_val,
    input  wire [7:0]  byte1,
    input  wire [7:0]  byte2,
    output reg  [15:0] ea_out
);

    // Addressing Mode Encodings
    localparam MODE_INH = 3'b000; // Inherent Mode
    localparam MODE_IMM = 3'b001; // Immediate Mode
    localparam MODE_DIR = 3'b010; // Direct Mode
    localparam MODE_EXT = 3'b011; // Extended Mode
    localparam MODE_IDX = 3'b100; // Indexed Mode
    localparam MODE_REL = 3'b101; // Relative Branch Mode

    // Sign-extended offsets (converted to 16-bit Two's Complement)
    wire [15:0] idx_offset5_sext;
    wire [15:0] idx_offset8_sext;
    wire [15:0] rel_offset8_sext;

    assign idx_offset5_sext = {{11{byte1[4]}}, byte1[4:0]}; // 5-bit to 16-bit
    assign idx_offset8_sext = {{8{byte2[7]}},  byte2};      // 8-bit to 16-bit
    assign rel_offset8_sext = {{8{byte1[7]}},  byte1};      // 8-bit to 16-bit

    // Pure combinational EA calculation
    always @(*) begin
        case (addr_mode)
            MODE_INH: begin
                ea_out = 16'h0000;
            end

            MODE_IMM: begin
                ea_out = 16'h0000;
            end

            MODE_DIR: begin
                // Concatenate Direct Page (MSB) with 8-bit offset (LSB)
                ea_out = {dp_val, byte1};
            end

            MODE_EXT: begin
                // Big-Endian 16-bit address: byte1 is MSB, byte2 is LSB
                ea_out = {byte1, byte2};
            end

            MODE_IDX: begin
                if (byte1[7] == 1'b0) begin
                    // 5-bit signed offset: n,X (-16 to +15)
                    ea_out = x_val + idx_offset5_sext;
                end else begin
                    case (byte1[4:0])
                        5'b00100: begin
                            // No offset: ,X
                            ea_out = x_val;
                        end
                        5'b01000: begin
                            // 8-bit signed offset: n,X (-128 to +127)
                            ea_out = x_val + idx_offset8_sext;
                        end
                        default: begin
                            // Default fallback for unsupported indexed postbytes
                            ea_out = x_val;
                        end
                    endcase
                end
            end

            MODE_REL: begin
                // Signed 8-bit relative offset added to post-fetch PC
                ea_out = pc_val + rel_offset8_sext;
            end

            default: begin
                ea_out = 16'h0000;
            end
        endcase
    end

endmodule