`timescale 1ns / 1ps

module tb_PC_Datapath;
    reg clk;
    reg reset;
    reg pc_src;
    reg [31:0] instruction;

    wire [31:0] pc_out;
    wire [31:0] imm_out;

    integer errors = 0;

    PC_Datapath uut (
        .clk(clk),
        .reset(reset),
        .pc_src(pc_src),
        .instruction(instruction),
        .pc_out(pc_out),
        .imm_out(imm_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task check_val;
        input [31:0] actual;
        input [31:0] expected;
        input [255:0] label;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: got 0x%08h, expected 0x%08h", label, actual, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: 0x%08h", label, actual);
            end
        end
    endtask

    initial begin
        reset = 1;
        pc_src = 0;
        instruction = 32'b0;
        #12;
        reset = 0;

        // 1. I-type (-5): addi x1, x0, -5
        pc_src = 0;
        instruction = 32'hFFB00093;
        #2;
        check_val(imm_out, 32'hFFFFFFFB, "I-type imm (-5)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h00000004, "PC+4 after I-type");

        // 2. S-type (+4): sw x1, 4(x2)
        pc_src = 0;
        instruction = 32'h00112223;
        #2;
        check_val(imm_out, 32'h00000004, "S-type imm (+4)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h00000008, "PC+4 after S-type");

        // 3. U-type (LUI - Extra #1): lui x5, 0x10000 -> 0x10000000
        pc_src = 0;
        instruction = 32'h100002B7;
        #2;
        check_val(imm_out, 32'h10000000, "U-type imm (LUI 0x10000)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h0000000C, "PC+4 after U-type");

        // 4. B-type (+8): beq x0, x0, +8
        pc_src = 1;
        instruction = 32'h00000463;
        #2;
        check_val(imm_out, 32'h00000008, "B-type imm (+8)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h00000014, "PC branch (+8)");

        // 5. B-type (-8): beq x0, x0, -8
        pc_src = 1;
        instruction = 32'hFE000CE3;
        #2;
        check_val(imm_out, 32'hFFFFFFF8, "B-type imm (-8)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h0000000C, "PC branch (-8)");

        // 6. J-type (JAL +16): jal x1, +16
        pc_src = 1;
        instruction = 32'h010000EF;
        #2;
        check_val(imm_out, 32'h00000010, "J-type imm (+16)");
        @(posedge clk); #1;
        check_val(pc_out, 32'h0000001C, "PC JAL (+16)");

        if (errors == 0)
            $display("=== tb_PC_Datapath: ALL CHECKS PASSED ===");
        else
            $display("=== tb_PC_Datapath: FAILED (%0d errors) ===", errors);
        $finish;
    end
endmodule
