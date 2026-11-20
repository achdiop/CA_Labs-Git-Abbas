`timescale 1ns / 1ps

module tb_TopLevelProcessor;
    reg clk;
    reg reset;
    wire [31:0] result_out;

    TopLevelProcessor uut (
        .clk(clk),
        .reset(reset),
        .result_out(result_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100MHz Clock
    end

    initial begin
        reset = 1;
        #10;
        reset = 0;

        // Run simulation for sufficient time
        #200;
        $finish;
    end

    initial begin
        $monitor("Time=%0t | PC=%h | Result=%h", $time, uut.pc, result_out);
    end
endmodule