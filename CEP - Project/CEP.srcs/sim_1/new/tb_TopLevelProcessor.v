`timescale 1ns / 1ps

// Self-Checking Core Testbench: Verifies LUI, Signed BLT, ANDI, JAL, JALR, Stack, and MMIO
module tb_TopLevelProcessor;
    reg         clk;
    reg         reset;
    reg  [15:0] sw_in;
    reg         soft_rst_in;
    wire [15:0] leds_out;
    wire [31:0] result_out;
    wire [31:0] pc_out;
    wire [31:0] instr_out;
    wire        mem_write_out;
    wire [31:0] write_data_out;

    integer errors = 0;

    TopLevelProcessor #(
        .MEM_FILE("unit_test_sim.hex")
    ) uut (
        .clk(clk),
        .reset(reset),
        .sw_in(sw_in),
        .soft_rst_in(soft_rst_in),
        .leds_out(leds_out),
        .result_out(result_out),
        .pc_out(pc_out),
        .instr_out(instr_out),
        .mem_write_out(mem_write_out),
        .write_data_out(write_data_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100 MHz simulation clock
    end

    task check32;
        input [31:0] actual;
        input [31:0] expected;
        input [511:0] name;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: got 0x%08h, expected 0x%08h", name, actual, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s = 0x%08h", name, actual);
            end
        end
    endtask

    initial begin
        reset       = 1;
        sw_in       = 16'h0000;
        soft_rst_in = 1'b0;

        repeat (3) @(posedge clk);
        reset = 0;

        // Run enough cycles to execute LUI, signed BLT, ANDI, JAL, stack push/pop, JALR, MMIO sw
        repeat (40) @(posedge clk);

        check32(uut.Reg_Inst.registers[8],  32'h10000000, "Extra #1 LUI (s0 = 0x10000000)");
        check32(uut.Reg_Inst.registers[5],  32'hABCDE000, "Extra #1 LUI (t0 = 0xABCDE000)");
        check32(uut.Reg_Inst.registers[9],  32'h00000000, "Extra #2 Signed BLT (-5 < +3 skipped s1=999)");
        check32(uut.Reg_Inst.registers[29], 32'h0000000A, "Extra #3 ANDI (0x5A & 0x0F = 0x0A)");
        check32(uut.Reg_Inst.registers[10], 32'h0000000F, "JAL/Stack/JALR return value (a0 = 15)");
        check32(uut.Reg_Inst.registers[2],  32'h000003FC, "Stack pointer balanced (sp = 0x3FC)");
        check32({16'b0, leds_out},          32'h0000000F, "MMIO LED write (leds_out = 15)");

        if (errors == 0)
            $display("=== tb_TopLevelProcessor: ALL CHECKS PASSED ===");
        else
            $display("=== tb_TopLevelProcessor: FAILED (%0d errors) ===", errors);
        $finish;
    end
endmodule
