`timescale 1ns / 1ps

// End-to-End System Testbench for Top_FSM (Clock Divider + Debouncers + RV32I Core + MMIO)
// Instantiates both Task 1 (Lab 10 Countdown FSM) and Task 2a/2b (Recursive Fibonacci)
// using fast simulation parameters (CLK_HALF_PERIOD=2, DEBOUNCE_LIMIT=2).
module tb_Top_FSM;
    reg         clk;
    reg         reset_btn;
    reg         t1_soft_rst;
    reg  [15:0] t1_sw;
    wire [15:0] t1_leds;

    reg         t2_soft_rst;
    reg  [15:0] t2_sw;
    wire [15:0] t2_leds;

    integer errors = 0;

    // 100 MHz board clock (10 ns period)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // --- DUT 1: Task 1 (Lab 10 Countdown FSM) ---
    Top_FSM #(
        .CLK_HALF_PERIOD(2),
        .DEBOUNCE_LIMIT(2),
        .MEM_FILE("task1_fsm_sim.hex")
    ) dut_task1 (
        .clk(clk),
        .reset_btn(reset_btn),
        .soft_rst_btn(t1_soft_rst),
        .sw(t1_sw),
        .leds(t1_leds)
    );

    // --- DUT 2: Task 2a/2b (Recursive Fibonacci) ---
    Top_FSM #(
        .CLK_HALF_PERIOD(2),
        .DEBOUNCE_LIMIT(2),
        .MEM_FILE("task2_fibonacci_sim.hex")
    ) dut_task2 (
        .clk(clk),
        .reset_btn(reset_btn),
        .soft_rst_btn(t2_soft_rst),
        .sw(t2_sw),
        .leds(t2_leds)
    );

    task wait_cpu_cycles;
        input integer n;
        integer k;
        begin
            for (k = 0; k < n; k = k + 1)
                @(posedge dut_task1.cpu_clk);
        end
    endtask

    task expect_led;
        input [15:0] actual;
        input [15:0] expected;
        input [511:0] msg;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: got %0d (0x%04h), expected %0d (0x%04h)", msg, actual, actual, expected, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: LEDs = %0d (0x%04h)", msg, actual, actual);
            end
        end
    endtask

    // Track Task 1 LED transitions automatically
    reg [15:0] prev_t1_led;
    always @(posedge dut_task1.cpu_clk) begin
        if (t1_leds !== prev_t1_led) begin
            $display("  [Task 1 @ %0t] LEDs -> %0d (sp=0x%03h)", $time, t1_leds, dut_task1.core.Reg_Inst.registers[2]);
            prev_t1_led <= t1_leds;
        end
    end

    initial begin
        prev_t1_led = 16'hFFFF;
        reset_btn   = 1'b1;
        t1_soft_rst = 1'b0;
        t1_sw       = 16'h0000;
        t2_soft_rst = 1'b0;
        t2_sw       = 16'h0000;

        // Hold reset long enough for debouncer + cpu_clk edges
        wait_cpu_cycles(6);
        reset_btn = 1'b0;
        wait_cpu_cycles(15);

        // =====================================================================
        // PART A: Verify Task 1 (Lab 10 Countdown FSM)
        // =====================================================================
        $display("\n--- PART A: Task 1 Lab 10 Countdown FSM ---");
        expect_led(t1_leds, 16'd0, "Task 1 idle state (sw=0)");

        // Apply switch = 3, then clear switch after capture to prove switch changes are ignored
        t1_sw = 16'd3;
        wait_cpu_cycles(14);
        expect_led(t1_leds, 16'd3, "Task 1 captured count = 3");
        t1_sw = 16'd0;

        // Wait for countdown 3 -> 2 -> 1 -> 0 to finish
        wait_cpu_cycles(120);
        expect_led(t1_leds, 16'd0, "Task 1 returned to idle after countdown");

        // Trigger count = 8 and assert soft-reset (BTNU) mid-countdown
        t1_sw = 16'd8;
        wait_cpu_cycles(14);
        t1_sw = 16'd0;
        expect_led(t1_leds, 16'd8, "Task 1 started count = 8");
        t1_soft_rst = 1'b1;
        wait_cpu_cycles(15);
        t1_soft_rst = 1'b0;
        wait_cpu_cycles(15);
        expect_led(t1_leds, 16'd0, "Task 1 soft-reset immediately cleared LEDs");

        // =====================================================================
        // PART B: Verify Task 2a/2b (Recursive Fibonacci with LUI, BLT, ANDI)
        // =====================================================================
        $display("\n--- PART B: Task 2a/2b Recursive Fibonacci ---");

        // Test fib(6) = 8 with upper bits set (0xFF06) to verify ANDI masking
        t2_sw = 16'hFF06;
        wait_cpu_cycles(600);
        expect_led(t2_leds, 16'd8, "Task 2 fib(6) with ANDI mask (SW=0xFF06)");

        // Test fib(7) = 13
        t2_sw = 16'h0007;
        wait_cpu_cycles(1000);
        expect_led(t2_leds, 16'd13, "Task 2 fib(7) (SW=0x0007)");

        // Test fib(10) = 55
        t2_sw = 16'h000A;
        wait_cpu_cycles(3500);
        expect_led(t2_leds, 16'd55, "Task 2 fib(10) (SW=0x000A)");

        // Test base case fib(1) = 1 (wait for any in-flight fib(10) iteration to finish first)
        t2_sw = 16'h0001;
        wait_cpu_cycles(2200);
        expect_led(t2_leds, 16'd1, "Task 2 base case fib(1) via BLT");

        // Test base case fib(0) = 0 via BLT
        t2_sw = 16'h0000;
        wait_cpu_cycles(50);
        expect_led(t2_leds, 16'd0, "Task 2 base case fib(0) via BLT");

        if (errors == 0)
            $display("\n=== tb_Top_FSM: ALL SYSTEM CHECKS PASSED ===");
        else
            $display("\n=== tb_Top_FSM: FAILED (%0d errors) ===", errors);
        $finish;
    end
endmodule
