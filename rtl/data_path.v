module datapath (
    input  wire        clk,
    input  wire        rst,
    input  wire        ir_load,
    input  wire        b1_load,
    input  wire        b2_load,
    input  wire        temp_hi_load,
    input  wire [1:0]  addr_sel,
    input  wire [2:0]  addr_mode,
    input  wire        is_16bit,
    input  wire        op_a_sel,
    input  wire [7:0]  reg_a,
    input  wire [7:0]  reg_b,
    input  wire [15:0] reg_pc,
    input  wire [7:0]  reg_cc,
    input  wire [7:0]  alu_result,
    input  wire [7:0]  alu_cc_out,
    input  wire [15:0] ea_out,
    input  wire [7:0]  mem_data_out,
    output reg  [7:0]  ir,
    output reg  [7:0]  byte1,
    output reg  [7:0]  byte2,
    output wire [7:0]  tfr_postbyte,
    output wire [7:0]  op_a,
    output wire [7:0]  op_b,
    output wire [7:0]  data_in_8,
    output wire [15:0] data_in_16,
    output wire [7:0]  cc_to_rf,
    output wire [15:0] pc_new,
    output reg  [15:0] mem_addr,
    output wire [7:0]  mem_data_in
);

    localparam [1:0] ADDR_PC    = 2'b00;
    localparam [1:0] ADDR_EA    = 2'b01;
    localparam [1:0] ADDR_EA_P1 = 2'b10;
    localparam [2:0] MODE_IMM   = 3'b001;

    reg [7:0] temp_hi;

    always @(posedge clk) begin
        if (rst) begin
            ir      <= 8'h00;
            byte1   <= 8'h00;
            byte2   <= 8'h00;
            temp_hi <= 8'h00;
        end else begin
            if (ir_load) begin
                ir      <= mem_data_out;
                byte1   <= 8'h00;
                byte2   <= 8'h00;
            end
            if (b1_load) begin
                byte1 <= mem_data_out;
            end
            if (b2_load) begin
                byte2 <= mem_data_out;
            end
            if (temp_hi_load) begin
                temp_hi <= mem_data_out;
            end
        end
    end

    always @(*) begin
        case (addr_sel)
            ADDR_PC:    mem_addr = reg_pc;
            ADDR_EA:    mem_addr = ea_out;
            ADDR_EA_P1: mem_addr = ea_out + 16'd1;
            default:    mem_addr = reg_pc;
        endcase
    end

    assign mem_data_in  = alu_result;
    assign op_a         = op_a_sel ? reg_b : reg_a;
    assign op_b         = (addr_mode == MODE_IMM) ? byte1 : mem_data_out;
    assign data_in_8    = alu_result;
    assign data_in_16   = (addr_mode == MODE_IMM) ? {byte1, byte2} : {temp_hi, mem_data_out};
    assign pc_new       = ea_out;
    assign tfr_postbyte = byte1;

    assign cc_to_rf = is_16bit ? {reg_cc[7:4], data_in_16[15], (data_in_16 == 16'd0), 1'b0, reg_cc[0]}
                               : alu_cc_out;

endmodule