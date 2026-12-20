`timescale 1ns/1ps

module tb_demo;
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

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        rst = 1'b1;
        #20;
        rst = 1'b0;

        #5000;

        $display("PC = 0x%04X | A = 0x%02X | B = 0x%02X | X = 0x%04X | Y = 0x%04X | U = 0x%04X | CC = 0x%02X",
                 dbg_pc, dbg_a, dbg_b, dbg_x, dbg_y, dbg_u, dbg_cc);
        $display("RAM[0x80]=0x%02X RAM[0x81]=0x%02X RAM[0x82]=0x%02X RAM[0x83]=0x%02X RAM[0x84]=0x%02X RAM[0x88]=0x%02X",
                 uut.u_mem.mem[8'h80], uut.u_mem.mem[8'h81], uut.u_mem.mem[8'h82],
                 uut.u_mem.mem[8'h83], uut.u_mem.mem[8'h84], uut.u_mem.mem[8'h88]);

        if (dbg_a == 8'h8D && dbg_b == 8'hAA && dbg_x == 16'h0083 &&
            dbg_y == 16'h2517 && dbg_u == 16'h0080 && uut.u_mem.mem[8'h88] == 8'h8D)
            $display("PROGRAM TEST PASSED!");
        else
            $display("PROGRAM TEST FAILED!");

        $stop;
    end
endmodule