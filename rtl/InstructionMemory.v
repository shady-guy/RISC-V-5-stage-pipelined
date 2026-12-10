module InstructionMemory (
    input clk,
    input [31:0] readAddr,
    output reg [31:0] inst
);

    reg [7:0] insts [0:127];
    integer i;

`ifdef SYNTHESIS
    always @(*) begin
        for (i = 0; i < 128; i = i + 1) begin
            insts[i] = 8'h00;
        end
        // Sample RV32I instructions (big-endian byte packing matching {insts[addr], ...})
        // addi x1, x0, 5  -> 32'h00500093
        {insts[0],  insts[1],  insts[2],  insts[3]}  = 32'h00500093;
        // addi x2, x0, 10 -> 32'h00a00113
        {insts[4],  insts[5],  insts[6],  insts[7]}  = 32'h00a00113;
        // add  x3, x1, x2 -> 32'h002081b3
        {insts[8],  insts[9],  insts[10], insts[11]} = 32'h002081b3;
        // sub  x4, x3, x1 -> 32'h40118233
        {insts[12], insts[13], insts[14], insts[15]} = 32'h40118233;
    end
`else
    initial begin
        for (i = 0; i < 128; i = i + 1) begin
            insts[i] = 8'h00;
        end
        $readmemb("TEST_INSTRUCTIONS6.dat", insts);
    end
`endif

    always @(posedge clk) begin
        if (readAddr >= 32'd128)
            inst <= 32'b0;
        else
            inst <= {insts[readAddr], insts[readAddr + 32'd1], insts[readAddr + 32'd2], insts[readAddr + 32'd3]};
    end

endmodule