module InstructionMemory (
    input [31:0] address,
    output [31:0] instruction
);
    reg [31:0] memory [63:0];
    
    initial begin
        // Load machine code from a hex file in your Vivado/simulation directory
        // Ensure you have a file named 'machine_code.hex' compiled appropriately
        $readmemh("C:/Users/abbas/Desktop/Lab 11/machine_code.hex", memory);
    end
    
    assign instruction = memory[address[31:2]]; // Word aligned read
endmodule