// Tek cevrimli RV32I cekirdegi; bellek arayuzleri disaridadir.
module top(
    input wire clk, reset,
    input wire irq_external, irq_timer, irq_software,
        input wire [31:0] instruction, data_rdata,
    input wire data_error,
    output wire [31:0] data_addr, data_wdata,
    output wire [3:0] data_wstrb,
    output wire [31:0] alu_result, pc_out,
    output wire zero,
    output reg halted
);


wire [6:0] opcode = instruction[6:0];
wire [2:0] funct3 = instruction[14:12];
wire [31:0] imm_i = {{20{instruction[31]}}, instruction[31:20]};
wire [31:0] imm_s = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
wire [31:0] imm_b = {{19{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0};
wire [31:0] imm_u = {instruction[31:12], 12'b0};
wire [31:0] imm_j = {{11{instruction[31]}}, instruction[31], instruction[19:12], instruction[20], instruction[30:21], 1'b0};
wire [31:0] rs1, rs2;
wire alu_write;
wire [3:0] alu_control;
wire [31:0] alu_b = (opcode == 7'b0010011) ? imm_i : rs2;
wire [31:0] branch_target = pc_out + imm_b;
wire [31:0] jump_target = pc_out + imm_j;
wire [31:0] jalr_target = (rs1 + imm_i) & 32'hfffffffe;
wire [31:0] shifted_load = data_rdata >> {data_addr[1:0], 3'b000};
reg [31:0] next_pc, write_data;
reg [3:0] store_mask;
reg do_write, bad, take_branch;
// Machine-mode trap and CSR state; direct mtvec, M mode only.
reg [31:0] csr_mtvec, csr_mepc, csr_mcause, csr_mtval, csr_mscratch, csr_mie;
reg mstatus_mie, mstatus_mpie;
reg [31:0] csr_old, csr_new, trap_cause, trap_value;
reg csr_valid, csr_ro, csr_do_write, is_mret;
wire [31:0] csr_src = funct3[2] ? {27'b0, instruction[19:15]} : rs1;
wire irq_pending = mstatus_mie && ((csr_mie[11] && irq_external) || (csr_mie[3] && irq_software) || (csr_mie[7] && irq_timer));
wire [31:0] irq_cause = (csr_mie[11] && irq_external) ? 32'h8000000b : ((csr_mie[3] && irq_software) ? 32'h80000003 : 32'h80000007);
wire trap_take = !reset && (irq_pending || bad);
assign data_addr = rs1 + ((opcode == 7'b0100011) ? imm_s : imm_i);
assign data_wdata = rs2 << {data_addr[1:0], 3'b000};
assign data_wstrb = (reset || trap_take) ? 4'b0 : store_mask;
pc pc_inst(.clk(clk), .reset(reset), .next_pc(trap_take ? csr_mtvec : (is_mret ? csr_mepc : next_pc)), .pc_out(pc_out));
control_unit control_inst(.opcode(opcode), .funct3(funct3), .funct7(instruction[31:25]), .RegWrite(alu_write), .ALUControl(alu_control));
reg_file regs(.clk(clk), .RegWrite(do_write && !reset && !trap_take), .ReadReg1(instruction[19:15]), .ReadReg2(instruction[24:20]), .WriteReg(instruction[11:7]), .WriteData(write_data), .ReadData1(rs1), .ReadData2(rs2));
alu alu_inst(.A(rs1), .B(alu_b), .Sel(alu_control), .Out(alu_result), .Zero(zero));
// Trap entry saves the interrupted/faulting PC; MRET restores MIE.
always @(posedge clk) begin
halted <= 1'b0;
if (reset) begin
csr_mtvec <= 0; csr_mepc <= 0; csr_mcause <= 0; csr_mtval <= 0; csr_mscratch <= 0; csr_mie <= 0;
mstatus_mie <= 0; mstatus_mpie <= 0;
end else if (trap_take) begin
csr_mepc <= {pc_out[31:2], 2'b00};
csr_mcause <= irq_pending ? irq_cause : trap_cause;
csr_mtval <= irq_pending ? 32'b0 : trap_value;
mstatus_mpie <= mstatus_mie; mstatus_mie <= 1'b0;
end else if (is_mret) begin
mstatus_mie <= mstatus_mpie; mstatus_mpie <= 1'b1;
end else if (opcode == 7'b1110011 && csr_valid && !csr_ro && csr_do_write) begin
case (instruction[31:20])
12'h300: begin mstatus_mie <= csr_new[3]; mstatus_mpie <= csr_new[7]; end
12'h304: csr_mie <= csr_new & 32'h00000888;
12'h305: csr_mtvec <= {csr_new[31:2], 2'b00};
12'h340: csr_mscratch <= csr_new;
12'h341: csr_mepc <= {csr_new[31:2], 2'b00};
12'h342: csr_mcause <= csr_new;
12'h343: csr_mtval <= csr_new;
default: begin end
endcase
end end
// CSR read and read-modify-write; unimplemented addresses are illegal.
always @(*) begin 
csr_old = 32'b0; csr_valid = 1'b1; csr_ro = 1'b0;
case (instruction[31:20]) 
12'h300: csr_old = {19'b0, 2'b11, 3'b0, mstatus_mpie, 3'b0, mstatus_mie, 3'b0};
12'h301: csr_old = 32'h40000100;
12'h304: csr_old = csr_mie;
12'h305: csr_old = csr_mtvec;
12'h340: csr_old = csr_mscratch;
12'h341: csr_old = csr_mepc;
12'h342: csr_old = csr_mcause;
12'h343: csr_old = csr_mtval;
12'h344: csr_old = {20'b0, irq_external, 3'b0, irq_timer, 3'b0, irq_software, 3'b0};
12'hf11, 12'hf12, 12'hf13, 12'hf14: begin csr_old = 0; csr_ro = 1'b1; end 
default: begin csr_valid = 1'b0; csr_old = 0; end 
endcase 
csr_do_write = 1'b0; csr_new = csr_old;
case (funct3) 
3'b001, 3'b101: begin csr_do_write = 1'b1; csr_new = csr_src; end 
3'b010, 3'b110: begin csr_do_write = |instruction[19:15]; csr_new = csr_old | csr_src; end 
3'b011, 3'b111: begin csr_do_write = |instruction[19:15]; csr_new = csr_old & ~csr_src; end 
default: begin end 
endcase 
end 
// Synchronous exception cause and trap value.
always @(*) begin 
trap_cause = 32'd2; trap_value = instruction;
case (opcode) 
7'b1101111: if (jump_target[1:0] != 0) begin trap_cause = 0; trap_value = jump_target; end 
7'b1100111: if (funct3 == 0 && jalr_target[1:0] != 0) begin trap_cause = 0; trap_value = jalr_target; end 
7'b1100011: if (take_branch && branch_target[1:0] != 0) begin trap_cause = 0; trap_value = branch_target; end 
7'b0000011: begin 
case (funct3) 
3'b001, 3'b101: if (data_addr[0]) begin trap_cause = 4; trap_value = data_addr; end else if (data_error) begin trap_cause = 5; trap_value = data_addr; end 
3'b010: if (data_addr[1:0] != 0) begin trap_cause = 4; trap_value = data_addr; end else if (data_error) begin trap_cause = 5; trap_value = data_addr; end 
3'b000, 3'b100: if (data_error) begin trap_cause = 5; trap_value = data_addr; end 
default: begin end 
endcase end 
7'b0100011: begin 
case (funct3) 
3'b001: if (data_addr[0]) begin trap_cause = 6; trap_value = data_addr; end else if (data_error) begin trap_cause = 7; trap_value = data_addr; end 
3'b010: if (data_addr[1:0] != 0) begin trap_cause = 6; trap_value = data_addr; end else if (data_error) begin trap_cause = 7; trap_value = data_addr; end 
3'b000: if (data_error) begin trap_cause = 7; trap_value = data_addr; end 
default: begin end 
endcase end 
7'b1110011: begin if (instruction == 32'h00000073) begin trap_cause = 11; trap_value = 0; end else if (instruction == 32'h00100073) begin trap_cause = 3; trap_value = pc_out; end end 
default: begin end 
endcase 
end 

always @(*) begin
next_pc = pc_out + 32'd4;
write_data = 32'b0;
store_mask = 4'b0; do_write = 1'b0; bad = 1'b0; take_branch = 1'b0; is_mret = 1'b0;
case (opcode)
    7'b0110011, 7'b0010011: begin do_write = alu_write; write_data = alu_result; if (!alu_write) bad = 1'b1; end
    7'b0110111: begin do_write = 1'b1; write_data = imm_u; end
    7'b0010111: begin do_write = 1'b1; write_data = pc_out + imm_u; end
    7'b1101111: begin do_write = 1'b1; write_data = pc_out + 32'd4; next_pc = jump_target; if (jump_target[1:0] != 0) bad = 1'b1; end
    7'b1100111: begin do_write = 1'b1; write_data = pc_out + 32'd4; next_pc = jalr_target; if (funct3 != 3'b000 || jalr_target[1:0] != 0) bad = 1'b1; end // JALR
    7'b1100011: begin
    case (funct3)
    3'b000: take_branch = (rs1 == rs2); 3'b001: take_branch = (rs1 != rs2);
    3'b100: take_branch = ($signed(rs1) < $signed(rs2)); 3'b101: take_branch = ($signed(rs1) >= $signed(rs2));
    3'b110: take_branch = (rs1 < rs2); 3'b111: take_branch = (rs1 >= rs2); default: bad = 1'b1;
    endcase if (take_branch) begin next_pc = branch_target; if (branch_target[1:0] != 0) bad = 1'b1; end end
    7'b0000011: begin do_write = 1'b1; case (funct3)
    3'b000: write_data = {{24{shifted_load[7]}}, shifted_load[7:0]}; 3'b100: write_data = {24'b0, shifted_load[7:0]};
    3'b001: begin write_data = {{16{shifted_load[15]}}, shifted_load[15:0]}; if (data_addr[0]) bad = 1'b1; end
    3'b101: begin write_data = {16'b0, shifted_load[15:0]}; if (data_addr[0]) bad = 1'b1; end
    3'b010: begin write_data = data_rdata; if (data_addr[1:0] != 0) bad = 1'b1; end default: bad = 1'b1;
    endcase end 7'b0100011: begin case (funct3)
    3'b000: store_mask = 4'b0001 << data_addr[1:0];
    3'b001: begin store_mask = 4'b0011 << data_addr[1:0]; if (data_addr[0]) bad = 1'b1; end
    3'b010: begin store_mask = 4'b1111; if (data_addr[1:0] != 0) bad = 1'b1; end default: bad = 1'b1;
    endcase end 
    7'b0001111: begin if (funct3 != 3'b000) bad = 1'b1; end 
    7'b1110011: begin 
    if (funct3 == 3'b000) begin 
    if (instruction == 32'h30200073) is_mret = 1'b1; else bad = 1'b1;
    end else if (funct3 == 3'b001 || funct3 == 3'b010 || funct3 == 3'b011 || funct3 == 3'b101 || funct3 == 3'b110 || funct3 == 3'b111) begin 
    do_write = 1'b1; write_data = csr_old;
    if (!csr_valid || (csr_ro && csr_do_write)) bad = 1'b1;
    end else bad = 1'b1;
    end 
    default: bad = 1'b1;
    endcase if (data_error && (opcode == 7'b0000011 || opcode == 7'b0100011)) bad = 1'b1; end endmodule