module TopLevelProcessor (
    input clk,
    input reset,
    output [31:0] result_out,
    output [31:0] pc_out,
    output [31:0] instr_out,
    output mem_write_out,
    output [31:0] write_data_out
);

    wire [31:0] pc, next_pc, pc_plus_4, branch_target, instr;
    wire [31:0] read_data1, read_data2, write_data, imm_ext, alu_in2, alu_result, mem_read_data;
    wire [3:0] alu_control;
    wire branch, mem_read, mem_to_reg, mem_write, alu_src, reg_write, zero, pc_src;
    wire [1:0] alu_op;

    assign pc_src = branch & zero;
    
    // Expose internal signals to the top-level FSM
    assign result_out = alu_result;
    assign pc_out = pc;
    assign instr_out = instr;
    assign mem_write_out = mem_write;
    assign write_data_out = read_data2;

    ProgramCounter PC_Inst (
        .clk(clk), .reset(reset), .pc_in(next_pc), .pc_out(pc)
    );

    InstructionMemory IM_Inst (
        .address(pc), .instruction(instr)
    );

    pcAdder PC_Add_Inst (
        .pc(pc), .pc_next(pc_plus_4)
    );

    branchAdder Branch_Add_Inst (
        .pc(pc), .imm(imm_ext), .branch_target(branch_target)
    );

    mux2 #(32) PC_Mux (
        .d0(pc_plus_4), .d1(branch_target), .sel(pc_src), .y(next_pc)
    );

    ControlUnit Ctrl_Inst (
        .opcode(instr[6:0]), .branch(branch), .mem_read(mem_read), 
        .mem_to_reg(mem_to_reg), .alu_op(alu_op), .mem_write(mem_write), 
        .alu_src(alu_src), .reg_write(reg_write)
    );

    RegisterFile Reg_Inst (
        .clk(clk), .reg_write(reg_write), 
        .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]), 
        .write_data(write_data), .read_data1(read_data1), .read_data2(read_data2)
    );

    immGen Imm_Inst (
        .instr(instr), .imm_out(imm_ext)
    );

    mux2 #(32) ALU_Mux (
        .d0(read_data2), .d1(imm_ext), .sel(alu_src), .y(alu_in2)
    );

    ALUControl ALU_Ctrl_Inst (
        .alu_op(alu_op), .funct_bits({instr[30], instr[14:12]}), .alu_control(alu_control)
    );

    ALU ALU_Inst (
        .a(read_data1), .b(alu_in2), .alu_control(alu_control), 
        .result(alu_result), .zero(zero)
    );

    DataMemory DataMem_Inst (
        .clk(clk), .mem_read(mem_read), .mem_write(mem_write), 
        .address(alu_result), .write_data(read_data2), .read_data(mem_read_data)
    );

    mux2 #(32) WB_Mux (
        .d0(alu_result), .d1(mem_read_data), .sel(mem_to_reg), .y(write_data)
    );

endmodule