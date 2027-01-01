// Tang Nano 9K: 27 MHz, active-low button and LEDs.
module tang_nano_9k(input wire sys_clk, sys_rst_n, output wire [5:0] led);
reg [1:0] rst_sync = 2'b00;
always @(posedge sys_clk or negedge sys_rst_n) begin
if (!sys_rst_n) rst_sync <= 2'b00; else rst_sync <= {rst_sync[0], 1'b1};
end
wire reset = !rst_sync[1];
wire [31:0] pc, addr, wdata, rdata; wire [3:0] wstrb; wire halted; reg [31:0] instr;
reg [31:0] ram [0:15]; reg [31:0] led_reg;
wire ram_sel = (addr[31:6] == 26'h4); wire led_sel = (addr[31:2] == 30'h80);
wire data_error = !(ram_sel || led_sel);
assign rdata = ram_sel ? ram[addr[5:2]] : (led_sel ? led_reg : 32'b0);
assign led = ~led_reg[5:0];
top cpu(.irq_external(1'b0), .irq_timer(1'b0), .irq_software(1'b0),.clk(sys_clk), .reset(reset), .instruction(instr), .data_rdata(rdata), .data_error(data_error), .data_addr(addr), .data_wdata(wdata), .data_wstrb(wstrb), .alu_result(), .pc_out(pc), .zero(), .halted(halted));
integer i;
always @(posedge sys_clk) begin
if (reset) led_reg <= 32'b0; else begin
for (i = 0; i < 4; i = i + 1) begin
if (wstrb[i] && ram_sel) ram[addr[5:2]][8*i +: 8] <= wdata[8*i +: 8];
if (wstrb[i] && led_sel) led_reg[8*i +: 8] <= wdata[8*i +: 8];
end end end // memory writes
// On-board smoke program: 0x15 pass, 0x2a fail.
localparam CSR_TEST = 1'b1; // 1: trap_csr_test.S, 0: original smoke program 
localparam LED_SHOW = 1'b1;
always @(*) begin
if (LED_SHOW) case (pc[8:0])
9'h000: instr = {12'h200,5'd0,3'b000,5'd1,7'h13};
9'h004: instr = {12'h001,5'd0,3'b000,5'd2,7'h13};
9'h008: instr = {12'h020,5'd0,3'b000,5'd3,7'h13};
9'h00c: instr = {12'h001,5'd0,3'b000,5'd7,7'h13};
9'h010: instr = {12'h001,5'd2,3'b101,5'd5,7'h13};
9'h014: instr = {7'b0,5'd2,5'd5,3'b110,5'd5,7'h33};
9'h018: instr = {7'b0,5'd5,5'd1,3'b010,5'b0,7'h23};
9'h01c: instr = {20'h00200,5'd4,7'h37};
9'h020: instr = {12'hfff,5'd4,3'b000,5'd4,7'h13};
9'h024: instr = {1'b1,6'b111111,5'd0,5'd4,3'b001,4'b1110,1'b1,7'h63};
9'h028: instr = {1'b0,6'b0,5'd3,5'd2,3'b000,4'b0110,1'b0,7'h63};
9'h02c: instr = {12'h001,5'd2,3'b001,5'd2,7'h13};
9'h030: instr = {1'b1,6'b111111,5'd0,5'd0,3'b000,4'b0000,1'b1,7'h63};
9'h034: instr = {12'h001,5'd2,3'b101,5'd2,7'h13};
9'h038: instr = {12'h001,5'd2,3'b001,5'd5,7'h13};
9'h03c: instr = {7'b0,5'd2,5'd5,3'b110,5'd5,7'h33};
9'h040: instr = {7'b0,5'd5,5'd1,3'b010,5'b0,7'h23};
9'h044: instr = {20'h00200,5'd4,7'h37};
9'h048: instr = {12'hfff,5'd4,3'b000,5'd4,7'h13};
9'h04c: instr = {1'b1,6'b111111,5'd0,5'd4,3'b001,4'b1110,1'b1,7'h63};
9'h050: instr = {1'b0,6'b0,5'd7,5'd2,3'b000,4'b0110,1'b0,7'h63};
9'h054: instr = {12'h001,5'd2,3'b101,5'd2,7'h13};
9'h058: instr = {1'b1,6'b111111,5'd0,5'd0,3'b000,4'b0000,1'b1,7'h63};
9'h05c: instr = {12'h001,5'd2,3'b001,5'd2,7'h13};
9'h060: instr = {1'b1,6'b111101,5'd0,5'd0,3'b000,4'b1000,1'b1,7'h63};
default: instr = 32'h00000013;
endcase else if (CSR_TEST) case (pc[8:0])

32'h00: instr = 32'h20000093; 32'h04: instr = 32'h02a00113; 
32'h08: instr = 32'h0020a023; 32'h0c: instr = 32'h00000413; 
32'h10: instr = 32'h10000193; 32'h14: instr = 32'h30519073; 
32'h18: instr = 32'h30502273; 32'h1c: instr = 32'h0a419e63; 
32'h20: instr = 32'h05500293; 32'h24: instr = 32'h34029373; 
32'h28: instr = 32'h0a031863; 32'h2c: instr = 32'h340023f3; 
32'h30: instr = 32'h0a539463; 32'h34: instr = 32'h08c0006f; 
32'hc0: instr = 32'h00000073; 32'hc4: instr = 32'h00100493; 
32'hc8: instr = 32'h00941863; 32'hcc: instr = 32'h01500113; 
32'hd0: instr = 32'h0020a023; 32'hd4: instr = 32'h0000006f; 
32'hd8: instr = 32'h0000006f; 
32'h100: instr = 32'h34202573; 32'h104: instr = 32'h00b00593; 
32'h108: instr = 32'hfcb518e3; 32'h10c: instr = 32'h34102673; 
32'h110: instr = 32'h0c000693; 32'h114: instr = 32'hfcd612e3; 
32'h118: instr = 32'h00460613; 32'h11c: instr = 32'h34161073; 
32'h120: instr = 32'h00100413; 32'h124: instr = 32'h30200073; 
default: instr = 32'h00000013; 
endcase else case (pc[8:0]) 
32'h00: instr = 32'h10000093; 32'h04: instr = 32'h02a00113;
32'h08: instr = 32'h0020a023; 32'h0c: instr = 32'h0000a183;
32'h10: instr = 32'h00311a63; 32'h14: instr = 32'h20000213;
32'h18: instr = 32'h01500293; 32'h1c: instr = 32'h00522023;
32'h20: instr = 32'h0000006f; 32'h24: instr = 32'h20000213;
32'h28: instr = 32'h02a00293; 32'h2c: instr = 32'h00522023;
32'h30: instr = 32'h0000006f; default: instr = 32'b0;
endcase if (|pc[31:9]) instr = CSR_TEST ? 32'h00000013 : 32'b0; end endmodule