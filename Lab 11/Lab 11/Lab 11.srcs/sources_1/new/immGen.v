module immGen (
    input [31:0] instr,
    output reg [31:0] imm_out
);
    always @(*) begin
        case (instr[6:0])
            7'b0010011, 7'b0000011: // I-type (ALU immediate, Load)
                imm_out = {{20{instr[31]}}, instr[31:20]};
            7'b0100011: // S-type (Store)
                imm_out = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            7'b1100011: // B-type (Branch)
                imm_out = {{20{instr[31]}}, instr[7], instr[30:25], instr[11:8], 1'b0};
            default: imm_out = 32'b0;
        endcase
    end
endmodule