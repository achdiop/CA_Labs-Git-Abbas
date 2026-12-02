# ==============================================================================
# CEP Task 2a / 2b: Recursive Fibonacci Calculator with Stack & 3 New RV32I Ops
# ==============================================================================
# Demonstrates ALL THREE newly implemented RV32I instructions:
#   1. LUI  - Loads MMIO base (0x1000_0000) and 1 MHz software delay constant
#   2. BLT  - Signed base-case check (n < 2) in recursive FIB & sequence loop bound
#   3. ANDI - Extracts n = SW[3:0] (0..15) and mode bit SW[4] from switch input
#
# Demonstrates mandatory stack usage:
#   - Deep recursive calls in FIB(n), pushing/popping 12-byte stack frames
#     (ra, s1, s2) up to depth 15 (180 bytes within 1 KB Data RAM).
#   - Nested DELAY_SUB subroutine saving/restoring ra on stack.
#
# FPGA Operation (Basys 3 @ 1 MHz):
#   - SW[3:0] = binary n (0..15); fib(15) = 610 (0x0262), fits on 16 LEDs.
#   - SW[4] = 0 : Immediately computes & displays fib(n) on LED[15:0].
#   - SW[4] = 1 : Animates fib(0), fib(1), ..., fib(n) on LED[15:0] (~0.52 s/step).
#   - BTNU      : Soft-reset / interrupt sequence animation.
#   - BTNC      : Hardware master reset.
# ==============================================================================

.equ SP_INIT,     0x000003FC
.equ MMIO_UPPER,  0x10000
.equ DELAY_UPPER, 0x20

.text
.globl main

main:
    # Initialize stack pointer to top of 1 KB Data RAM
    addi sp, x0, SP_INIT

    # [EXTRA INSTRUCTION #1: LUI] Load MMIO base address 0x1000_0000
    lui  s0, MMIO_UPPER        # s0 = 0x1000_0000 (0:SW, 4:LED, 8:RST_BTN)

    # Clear LEDs on startup
    sw   x0, 4(s0)

MAIN_LOOP:
    # Read 16-bit switches via Memory-Mapped I/O
    lw   t0, 0(s0)

    # [EXTRA INSTRUCTION #3: ANDI] Extract n = SW[3:0] (0..15) and mode = SW[4]
    andi a0, t0, 15            # a0 = n (0..15)
    andi t1, t0, 16            # t1 = SW[4] (0 = single value, 16 = sequence mode)

    bne  t1, x0, SEQ_MODE

    # --- Mode 0 (SW[4] = 0): Compute fib(n) and display on LEDs ---
    jal  ra, FIB
    sw   a0, 4(s0)
    j    MAIN_LOOP

    # --- Mode 1 (SW[4] = 1): Display fib(0), fib(1), ..., fib(n) with delay ---
SEQ_MODE:
    mv   s3, a0                # s3 = target n
    addi s4, x0, 0             # s4 = index i = 0

SEQ_LOOP:
    mv   a0, s4                # argument i
    jal  ra, FIB               # a0 = fib(i)
    sw   a0, 4(s0)             # Display fib(i) on LEDs

    jal  ra, DELAY_SUB         # Visible ~0.524 s software delay at 1 MHz

    # Check soft-reset button (BTNU) to interrupt animation immediately
    lw   t2, 8(s0)
    bne  t2, x0, MAIN_LOOP

    addi s4, s4, 1             # i = i + 1
    addi t2, s3, 1             # t2 = n + 1
    # [EXTRA INSTRUCTION #2: BLT] Continue sequence while i < n + 1
    blt  s4, t2, SEQ_LOOP

    j    MAIN_LOOP

# ==============================================================================
# FIB(a0 = n) -> returns a0 = fib(n)
# Recursive procedure with full 12-byte stack frame (ra, s1, s2).
# ==============================================================================
FIB:
    # [EXTRA INSTRUCTION #2: BLT] Base case: if (n < 2) return n
    addi t0, x0, 2
    blt  a0, t0, FIB_BASE

    # Allocate 12-byte stack frame and save ra, s1, s2
    addi sp, sp, -12
    sw   ra, 8(sp)
    sw   s1, 4(sp)
    sw   s2, 0(sp)

    mv   s1, a0                # s1 = n

    # Recursive call 1: fib(n - 1)
    addi a0, s1, -1
    jal  ra, FIB
    mv   s2, a0                # s2 = fib(n - 1)

    # Recursive call 2: fib(n - 2)
    addi a0, s1, -2
    jal  ra, FIB               # a0 = fib(n - 2)

    # Combine results: fib(n) = fib(n - 1) + fib(n - 2)
    add  a0, s2, a0

    # Restore callee-saved registers & return address from stack
    lw   s2, 0(sp)
    lw   s1, 4(sp)
    lw   ra, 8(sp)
    addi sp, sp, 12

FIB_BASE:
    ret

# ==============================================================================
# DELAY_SUB() - ~0.524 s assembly delay loop at 1 MHz (polls soft-reset BTNU)
# ==============================================================================
DELAY_SUB:
    addi sp, sp, -4
    sw   ra, 0(sp)

    # [EXTRA INSTRUCTION #1: LUI] Load 131,072 iterations (4 cycles each @ 1 MHz)
    lui  t2, DELAY_UPPER
DLY_LOOP:
    lw   t1, 8(s0)
    bne  t1, x0, DLY_DONE
    addi t2, t2, -1
    bne  t2, x0, DLY_LOOP

DLY_DONE:
    lw   ra, 0(sp)
    addi sp, sp, 4
    ret
