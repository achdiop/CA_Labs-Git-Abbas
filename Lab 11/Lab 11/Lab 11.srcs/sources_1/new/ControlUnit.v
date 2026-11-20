module ControlUnit (
    input [6:0] opcode,
    output reg branch, mem_read, mem_to_reg, 
    output reg [1:0] alu_op,
    output reg mem_write, alu_src, reg_write
);
    always @(*) begin
        {branch, mem_read, mem_to_reg, mem_write, alu_src, reg_write, alu_op} = 8'b0;
        case(opcode)
            7'b0110011: {reg_write, alu_op} = 3'b1_10; // R-type
            7'b0000011: {alu_src, mem_to_reg, reg_write, mem_read} = 4'b1111; // lw
            7'b0100011: {alu_src, mem_write} = 2'b11; // sw
            7'b1100011: {branch, alu_op} = 3'b1_01; // beq
            7'b0010011: {alu_src, reg_write, alu_op} = 4'b1_1_00; // I-type ALU
        endcase
    end
endmodule