module ALUControl (
    input [1:0] alu_op,
    input [3:0] funct_bits, // {instr[30], instr[14:12]}
    output reg [3:0] alu_control
);
    always @(*) begin
        case (alu_op)
            2'b00: alu_control = 4'b0010; // ADD (for lw/sw/I-type)
            2'b01: alu_control = 4'b0110; // SUB (for beq)
            2'b10: case (funct_bits[2:0]) // R-type
                3'b000: alu_control = funct_bits[3] ? 4'b0110 : 4'b0010; // SUB or ADD
                3'b111: alu_control = 4'b0000; // AND
                3'b110: alu_control = 4'b0001; // OR
                default: alu_control = 4'b0000;
            endcase
            default: alu_control = 4'b0000;
        endcase
    end
endmodule