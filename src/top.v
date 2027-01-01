// Tek cevrimli RV32I cekirdegi; bellek arayuzleri disaridadir.
module top(
    input wire clk, reset,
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
assign data_addr = rs1 + ((opcode == 7'b0100011) ? imm_s : imm_i);
assign data_wdata = rs2 << {data_addr[1:0], 3'b000};
assign data_wstrb = (reset || halted || bad) ? 4'b0 : store_mask;
pc pc_inst(.clk(clk), .reset(reset), .next_pc((halted || bad) ? pc_out : next_pc), .pc_out(pc_out));
control_unit control_inst(.opcode(opcode), .funct3(funct3), .funct7(instruction[31:25]), .RegWrite(alu_write), .ALUControl(alu_control));
reg_file regs(.clk(clk), .RegWrite(do_write && !reset && !halted && !bad), .ReadReg1(instruction[19:15]), .ReadReg2(instruction[24:20]), .WriteReg(instruction[11:7]), .WriteData(write_data), .ReadData1(rs1), .ReadData2(rs2));
alu alu_inst(.A(rs1), .B(alu_b), .Sel(alu_control), .Out(alu_result), .Zero(zero));
always @(posedge clk) begin
if (reset) halted <= 1'b0;
else if (bad) halted <= 1'b1;
end
// Gecersiz veya hizasiz komut PC'yi durdurur, yan etkiyi engeller.
always @(*) begin
next_pc = pc_out + 32'd4;
write_data = 32'b0;
store_mask = 4'b0; do_write = 1'b0; bad = 1'b0; take_branch = 1'b0;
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
    endcase end 7'b0001111: begin if (funct3 != 3'b000) bad = 1'b1; end default: bad = 1'b1;
    endcase if (data_error && (opcode == 7'b0000011 || opcode == 7'b0100011)) bad = 1'b1; end endmodule