module PC_Datapath (
    input clk,
    input reset,
    input pc_src,                  // 0 = PC+4, 1 = Branch Target
    input [31:0] instruction,      // Injected instruction to test immGen
    output [31:0] pc_out,          // Current PC value
    output [31:0] imm_out          // Exposed to verify immediate generation
);

    wire [31:0] pc_plus_4;
    wire [31:0] branch_target;
    wire [31:0] next_pc;

    // 1. Program Counter
    ProgramCounter PC_Inst (
        .clk(clk),
        .reset(reset),
        .pc_in(next_pc),
        .pc_out(pc_out)
    );

    // 2. PC + 4 Adder
    pcAdder PC_Add_Inst (
        .pc(pc_out),
        .pc_next(pc_plus_4)
    );

    // 3. Immediate Generator
    immGen Imm_Inst (
        .instr(instruction),
        .imm_out(imm_out)
    );

    // 4. Branch Target Adder (PC + (imm << 1))
    branchAdder Branch_Add_Inst (
        .pc(pc_out),
        .imm(imm_out),
        .branch_target(branch_target)
    );

    // 5. Next PC Multiplexer
    mux2 #(32) PC_Mux (
        .d0(pc_plus_4),
        .d1(branch_target),
        .sel(pc_src),
        .y(next_pc)
    );

endmodule