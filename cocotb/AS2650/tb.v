`default_nettype none
`timescale 1ns/1ps

module tb (
	input clk,
	input rst_n,
	output flag,
	output test_pass
);

wire [45:0] iopads;

assign iopads[0] = rst_n;
assign flag = iopads[2];
tri0 [7:0] PORTA = iopads[26:19];
assign test_pass = PORTA == 8'hA5;

`ifdef USE_POWER_PINS
tri1 vddcore;
tri0 vsscore;
`endif

tri0 design_sel_0;
tri1 design_sel_1;
tri0 design_sel_2;
tri1 design_sel_3;
tri1 design_sel_4;

chip_top chip_top(
`ifdef USE_POWER_PINS
	.VDD(vddcore),
	.VSS(vsscore),
	.DVDD(vddcore),
	.DVSS(vsscore),
`endif
	.clk_PAD(clk),
	.input_PAD({design_sel_4, design_sel_3, design_sel_2, design_sel_1, design_sel_0}),
	.bidir_PAD(iopads)
);

tri1 CSn = iopads[27];
wire CLK = iopads[35];
wire DIO = iopads[36];
tri0 DO;
assign iopads[37] = DO;
tri1 WPn;
tri1 HOLDn;

W25Q128JVxIM spiflash(
	.CSn(CSn),
	.CLK(CLK),
	.DIO(DIO),
	.DO(DO),
	.WPn(WPn),
	.HOLDn(HOLDn)
);

endmodule

`default_nettype wire
