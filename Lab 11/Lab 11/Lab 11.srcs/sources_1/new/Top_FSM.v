`timescale 1ns / 1ps

module Top_FSM (
    input clk,          // 100MHz fast clock from the FPGA board
    input reset_btn,    // Master reset button
    input [1:0] sw,     // 2 switches to select what to observe
    output [15:0] leds  // 16 LEDs on the FPGA board
);

    wire slow_clk;
    wire rst_debounced;
    
    // Wires to catch outputs from the TopLevelProcessor
    wire [31:0] alu_result;
    wire [31:0] pc_val;
    wire [31:0] instruction;
    wire mem_write;
    wire [31:0] write_data;

    // Output from Switches Module
    wire [15:0] switch_leds;

    // 1. Clock Divider (Reduces 100MHz to 1Hz for observation)
    clock_divider clk_div_inst (
        .clk_in(clk),
        .rst(rst_debounced),
        .clk_out(slow_clk)
    );

    // 2. Debouncer (Cleans up the physical reset button signal)
    debouncer debounce_rst (
        .clk(clk),
        .pbin(reset_btn),
        .pbout(rst_debounced)
    );

    // 3. The RISC-V Processor Core (Driven by the slow clock)
    TopLevelProcessor core (
        .clk(slow_clk),
        .reset(rst_debounced),
        .result_out(alu_result),
        .pc_out(pc_val),
        .instr_out(instruction),
        .mem_write_out(mem_write),
        .write_data_out(write_data)
    );

    // 4. Memory-Mapped IO (Writes to LEDs during a Store Word instruction)
    switches switch_mod (
        .clk(slow_clk),
        .rst(rst_debounced),
        .writeData(write_data),
        .writeEnable(mem_write),
        .readEnable(1'b0),
        .memAddress(alu_result[31:2]),
        .readData(),
        .leds(switch_leds)
    );

    // 5. Output FSM / Multiplexer
    reg [15:0] display_out;

    always @(*) begin
        case (sw)
            2'b00: display_out = alu_result[15:0];   // Mode 0: Show ALU Result
            2'b01: display_out = pc_val[15:0];       // Mode 1: Show Program Counter (PC)
            2'b10: display_out = instruction[15:0];  // Mode 2: Show Current Instruction
            2'b11: display_out = switch_leds;        // Mode 3: Show Memory-Mapped Written Value
            default: display_out = 16'd0;
        endcase
    end

    assign leds = display_out;

endmodule