# CSR/ECALL/MRET smoke test; 0x15 pass, 0x2a fail
.section .text
.option norvc 
.globl _start 
_start: 
addi x1, x0, 0x200 
addi x2, x0, 0x2a 
sw x2, 0(x1) 
addi x8, x0, 0 
addi x3, x0, 0x100 
csrrw x0, mtvec, x3 
csrrs x4, mtvec, x0 
bne x3, x4, fail 
addi x5, x0, 0x55 
csrrw x6, mscratch, x5 
bne x6, x0, fail 
csrrs x7, mscratch, x0 
bne x7, x5, fail 
jal x0, ecall_here 
.org 0xc0 
ecall_here: 
ecall 
addi x9, x0, 1 
bne x8, x9, fail 
addi x2, x0, 0x15 
sw x2, 0(x1) 
pass: 
jal x0, pass 
fail: 
jal x0, fail 
.org 0x100 
handler: 
csrrs x10, mcause, x0 
addi x11, x0, 11 
bne x10, x11, fail 
csrrs x12, mepc, x0 
addi x13, x0, 0xc0 
bne x12, x13, fail 
addi x12, x12, 4 
csrrw x0, mepc, x12 
addi x8, x0, 1 
mret 
