# ==============================================================================
# CEP Task 1: Lab 10 Countdown FSM Assembly (1 MHz Single-Cycle RV32I Processor)
# ==============================================================================
# Adapted & fixed from Lab 10/task2.s for the CEP 1 MHz processor & MMIO map:
#   - 0x1000_0000 : Switches (Read-only, 16-bit)
#   - 0x1000_0004 : LEDs (Read/Write, 16-bit)
#   - 0x1000_0008 : Soft-Reset Button BTNU (Read-only, 1-bit)
#   - 0x0000_0000 - 0x0000_03FF : Data RAM & Stack (sp = 0x0000_03FC)
#
# Timing at 1 MHz processor clock:
#   DELAY_LOOP = 4 instructions = 4 cycles/iteration (4 us/iteration)
#   DELAY_UPPER = 0x20 -> lui t2, 0x20 = 131,072 iterations -> ~0.524 s per tick
#   (For fast behavioral simulation, use task1_fsm_sim.s with DELAY_SIM = 4)
# ==============================================================================

.equ SP_INIT,     0x000003FC
.equ MMIO_UPPER,  0x10000
.equ DELAY_UPPER, 0x20

.text
.globl main

main:
    # Initialize stack pointer to top of 1 KB Data RAM
    addi sp, x0, SP_INIT

    # Load MMIO base & peripheral addresses using LUI + ADDI
    lui  a1, MMIO_UPPER        # a1 = 0x1000_0000 (SW_ADDR)
    addi a2, a1, 4             # a2 = 0x1000_0004 (LED_ADDR)
    addi a3, a1, 8             # a3 = 0x1000_0008 (RST_ADDR)

    # Clear LEDs on startup
    sw   x0, 0(a2)

WAIT_STATE:
    # Poll switches; stay in input-waiting state while switch input == 0
    lw   t0, 0(a1)
    beq  t0, x0, WAIT_STATE

    # Non-zero input captured: pass as argument a0 to countdown subroutine
    mv   a0, t0
    jal  ra, COUNTDOWN_SUB

    # Automatically return to input-waiting state
    j    WAIT_STATE

# ==============================================================================
# COUNTDOWN_SUB(a0 = initial count)
# Uses stack to preserve ra and s0. Displays count on LEDs, ignores switches
# during countdown, polls memory-mapped soft-reset inside the 1 MHz delay loop.
# ==============================================================================
COUNTDOWN_SUB:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s0, 8(sp)

    mv   s0, a0                # s0 = current countdown value

COUNTDOWN_LOOP:
    # Display current counter value on LEDs
    sw   s0, 0(a2)

    # 1 MHz assembly delay loop (~0.524 s per step) with responsive reset poll
    lui  t2, DELAY_UPPER       # t2 = 131,072 iterations (4 cycles each @ 1 MHz)
DELAY_LOOP:
    lw   t1, 0(a3)             # Poll memory-mapped soft-reset button (BTNU)
    bne  t1, x0, RESET_HIT     # Immediately reset FSM if pressed
    addi t2, t2, -1
    bne  t2, x0, DELAY_LOOP

    # Decrement counter and continue while s0 > 0 (blt x0, s0)
    addi s0, s0, -1
    blt  x0, s0, COUNTDOWN_LOOP

    # Counter reached zero: clear LEDs and exit cleanly
    sw   x0, 0(a2)
    j    ENDING

RESET_HIT:
    # Clear counter/LEDs and immediately return to input-waiting state
    sw   x0, 0(a2)

ENDING:
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
