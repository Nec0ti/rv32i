module top (
    input wire clk,
    input wire reset,
    input wire [31:0] instruction,
    output wire [31:0] alu_result,
    output wire zero,
    output wire [31:0] pc_out
);

wire RegWrite;
wire [3:0] ALUControl;
wire [31:0] ReadData1;
wire [31:0] ReadData2;
pc pc_inst (
    .clk(clk),
    .reset(reset),
    .next_pc(pc_out + 32'd4),
    .pc_out(pc_out)
);

control_unit control_inst (
    .opcode(instruction[6:0]),
    .funct3(instruction[14:12]),
    .funct7(instruction[31:25]),
    .RegWrite(RegWrite),
    .ALUControl(ALUControl)
);

reg_file reg_file_inst (
    .clk(clk),
    .RegWrite(RegWrite & ~reset),
    .ReadReg1(instruction[19:15]),
    .ReadReg2(instruction[24:20]),
    .WriteReg(instruction[11:7]),
    .WriteData(alu_result),
    .ReadData1(ReadData1),
    .ReadData2(ReadData2)
);

alu alu_inst (
    .A(ReadData1),
    .B(ReadData2),
    .Sel(ALUControl),
    .Out(alu_result),
    .Zero(zero)
);

endmodule