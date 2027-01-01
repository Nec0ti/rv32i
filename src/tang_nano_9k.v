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
top cpu(.clk(sys_clk), .reset(reset), .instruction(instr), .data_rdata(rdata), .data_error(data_error), .data_addr(addr), .data_wdata(wdata), .data_wstrb(wstrb), .alu_result(), .pc_out(pc), .zero(), .halted(halted));
integer i;
always @(posedge sys_clk) begin
if (reset) led_reg <= 32'b0; else begin
for (i = 0; i < 4; i = i + 1) begin
if (wstrb[i] && ram_sel) ram[addr[5:2]][8*i +: 8] <= wdata[8*i +: 8];
if (wstrb[i] && led_sel) led_reg[8*i +: 8] <= wdata[8*i +: 8];
end end end // memory writes
// On-board smoke program: 0x15 pass, 0x2a fail.
always @(*) begin case (pc)
32'h00: instr = 32'h10000093; 32'h04: instr = 32'h02a00113;
32'h08: instr = 32'h0020a023; 32'h0c: instr = 32'h0000a183;
32'h10: instr = 32'h00311a63; 32'h14: instr = 32'h20000213;
32'h18: instr = 32'h01500293; 32'h1c: instr = 32'h00522023;
32'h20: instr = 32'h0000006f; 32'h24: instr = 32'h20000213;
32'h28: instr = 32'h02a00293; 32'h2c: instr = 32'h00522023;
32'h30: instr = 32'h0000006f; default: instr = 32'b0;
endcase end endmodule