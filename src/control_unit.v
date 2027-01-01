module control_unit (
    output reg RegWrite,
    output reg [3:0] ALUControl,

    input wire [6:0] opcode,
    input wire [2:0] funct3,
    input wire [6:0] funct7
);

    always @(*) begin    
        RegWrite = 1'b0;
        ALUControl = 4'b0000;
        if (opcode == 7'b0110011) begin
            RegWrite = 1'b1;

            case ({funct7, funct3})
                10'b0000000_000: ALUControl = 4'b0000; // ADD
                10'b0100000_000: ALUControl = 4'b0001; // SUB
                10'b0000000_001: ALUControl = 4'b0110; // SLL
                10'b0000000_010: ALUControl = 4'b0101; // SLT
                10'b0000000_011: ALUControl = 4'b1001; // SLTU
                10'b0000000_100: ALUControl = 4'b0100; // XOR
                10'b0000000_101: ALUControl = 4'b0111; // SRL
                10'b0100000_101: ALUControl = 4'b1000; // SRA
                10'b0000000_110: ALUControl = 4'b0011; // OR
                10'b0000000_111: ALUControl = 4'b0010; // AND
                default: RegWrite = 1'b0;
            endcase
        end else if (opcode == 7'b0010011) begin
            RegWrite = 1'b1;
            case (funct3)
                3'b000: ALUControl = 4'b0000; // ADDI
                3'b010: ALUControl = 4'b0101; // SLTI
                3'b011: ALUControl = 4'b1001; // SLTIU
                3'b100: ALUControl = 4'b0100; // XORI
                3'b110: ALUControl = 4'b0011; // ORI
                3'b111: ALUControl = 4'b0010; // ANDI
                3'b001: if (funct7 == 7'b0000000) ALUControl = 4'b0110; else RegWrite = 1'b0;
                3'b101: begin
                    if (funct7 == 7'b0000000) ALUControl = 4'b0111;
                    else if (funct7 == 7'b0100000) ALUControl = 4'b1000;
                    else RegWrite = 1'b0;
                end
                default: RegWrite = 1'b0;
            endcase
        end
    end

endmodule