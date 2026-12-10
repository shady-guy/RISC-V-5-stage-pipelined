`timescale 1ns/1ps

module tb_riscv_sc;

    reg clk;
    reg start;
    wire dummy_out;
    wire [31:0] pc_out;
    wire [31:0] wb_data_out;
    wire wb_reg_write_out;

    integer cycle_count;

    FullyPipelinedCore riscv_DUT (
        .clk(clk),
        .start(start),
        .dummy_out(dummy_out),
        .pc_out(pc_out),
        .wb_data_out(wb_data_out),
        .wb_reg_write_out(wb_reg_write_out)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        cycle_count = 0;
        start = 1'b0;

        #12;
        start = 1'b1;

        #400;
        if (pc_out === 32'd0) begin
            $display("WARNING: pc_out remained 0 after reset release (check wr_pc / hazard logic).");
        end else begin
            $display("PASS: pc_out progressed to 0x%08h.", pc_out);
        end

        $display("Simulation finished at t=%0t ns after %0d cycles.", $time, cycle_count);
        $finish;
    end

    always @(posedge clk) begin
        cycle_count <= cycle_count + 1;
        if (start) begin
            $display("t=%0t ns | cyc=%0d | pc=0x%08h | wb_we=%b | wb_data=0x%08h",
                     $time, cycle_count, pc_out, wb_reg_write_out, wb_data_out);
        end
    end

endmodule