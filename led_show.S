# Six-LED comet. MMIO 0x200. RV32I, no compressed instructions.
# Delay intended for 27 MHz.
.option norvc
.section .text
.globl _start
_start:
    addi x1, x0, 512
    addi x2, x0, 1
    addi x3, x0, 32
    addi x7, x0, 1
right:
    srli x5, x2, 1
    or x5, x5, x2
    sw x5, 0(x1)
    lui x4, 0x200
right_delay:
    addi x4, x4, -1
    bne x4, x0, right_delay
    beq x2, x3, left_init
    slli x2, x2, 1
    beq x0, x0, right
left_init:
    srli x2, x2, 1
left:
    slli x5, x2, 1
    or x5, x5, x2
    sw x5, 0(x1)
    lui x4, 0x200
left_delay:
    addi x4, x4, -1
    bne x4, x0, left_delay
    beq x2, x7, right_init
    srli x2, x2, 1
    beq x0, x0, left
right_init:
    slli x2, x2, 1
    beq x0, x0, right
