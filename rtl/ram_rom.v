module ram_rom (
    input  wire        clk,
    input  wire        mem_we,
    input  wire [15:0] mem_addr,
    input  wire [7:0]  mem_data_in,
    output wire [7:0]  mem_data_out
);
    reg [7:0] mem [0:65536];
    integer i;

    initial begin
        for (i = 0; i < 65536; i = i + 1) begin
            mem[i] = 8'h00;
        end
        $readmemh("program.hex", mem);
    end

    assign mem_data_out = mem[mem_addr[7:0]];

    always @(posedge clk) begin
        if (mem_we) begin
            mem[mem_addr[7:0]] <= mem_data_in;
        end
    end
endmodule