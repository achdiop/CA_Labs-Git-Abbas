`timescale 1ns / 1ps

module tb_PC_Datapath;
    reg clk;
    reg reset;
    reg pc_src;
    reg [31:0] instruction;
    
    wire [31:0] pc_out;
    wire [31:0] imm_out;

    // Instantiate the Task 1 Datapath
    PC_Datapath uut (
        .clk(clk),
        .reset(reset),
        .pc_src(pc_src),
        .instruction(instruction),
        .pc_out(pc_out),
        .imm_out(imm_out)
    );

    // Clock generation (10ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        // Initialize Inputs
        reset = 1;
        pc_src = 0;
        instruction = 32'b0;

        #10;
        reset = 0;
    
        pc_src = 0; instruction = 32'hFFB00093; // I-Type (-5)
        #10; 
    
        pc_src = 0; instruction = 32'h00112223; // S-Type (4)
        #10;
    
        pc_src = 1; instruction = 32'h00000463; // B-Type (8)
        #10;

        pc_src = 1; instruction = 32'hFE000CE3; // B-Type (-8)
        #10;

        pc_src = 0; instruction = 32'h00000000; // NOP
        #10;

        $finish;
    end
endmodule