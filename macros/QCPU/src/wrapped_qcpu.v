`default_nettype none

module wrapped_qcpu(
`ifdef USE_POWER_PINS
	inout wire VSS,
	inout wire VDD,
`endif
	input clk_i,
	input rst_override_n,
	input [42:0] io_in,
	output [42:0] io_out,
	output [42:0] io_oe,
	output [42:0] io_pu,
	output [42:0] io_pd,
	output [42:0] io_cs,
	output [11:0] dac
);

wire rst_n = rst_override_n && io_in[0];

reg [7:0] RAM [127:0];
wire [6:0] sram_addr;
wire [7:0] sram_in;
wire [7:0] sram_out = RAM[sram_addr];
wire sram_gwe;
always @(posedge clk_i) begin
	if(rst_n) begin
		if(sram_gwe) RAM[sram_addr] <= sram_in;
	end else begin
		
	end
end

wire CS_ROM;
wire SCLK_ROM;
wire [3:0] ROM_DO;
wire ROM_OEB;
wire ROM_spi_mode;

wire [7:0] PORTA_DDR;
wire [7:0] PORTB_DDR;
wire [7:0] PORTC_DDR;
wire [7:0] PORTA;
wire [7:0] PORTB;
wire [7:0] PORTC;
wire txd;
wire spi_sclk;
wire spi_do;
wire M1;
wire pwm;
wire toggle;

assign io_out = {1'b0, PORTC, ROM_spi_mode ? 1'b0 : ROM_OEB, toggle, pwm, 1'b0, 1'b0, M1, 1'b0, spi_do, spi_sclk, 1'b0, txd, PORTB, PORTA, SCLK_ROM, CS_ROM, ROM_DO, 1'b0};

assign io_oe = ~{1'b1, ~PORTC_DDR, 1'b0, 1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0, ~PORTB_DDR, ~PORTA_DDR, 1'b0, 1'b0, ROM_spi_mode ? 1'b0 : ROM_OEB, ROM_spi_mode ? 1'b0 : ROM_OEB, ROM_spi_mode ? 1'b1 : ROM_OEB, ROM_spi_mode ? 1'b0 : ROM_OEB, 1'b1};

assign io_pu[24] = 1'b1;
assign io_pu[29] = 1'b1;
assign io_pu[14:7] = ~PORTA_DDR & PORTA;
assign io_pu[22:15] = ~PORTB_DDR & PORTB;
assign io_pu[41:34] = ~PORTC_DDR & PORTC;
assign io_pu[6:1] = 0;
assign io_pu[23] = 0;
assign io_pu[28:25] = 0;
assign io_pu[33:30] = 0;
assign io_pu[0] = 0;
assign io_pu[42] = 1'b1;

assign io_pd[4:1] = ~io_oe[3:0];
assign io_pd[14:7] = ~PORTA_DDR & ~PORTA;
assign io_pd[22:15] = ~PORTB_DDR & ~PORTB;
assign io_pd[41:34] = ~PORTC_DDR & ~PORTC;
assign io_pd[27] = 1'b0;
assign io_pd[30] = 1'b0;
assign io_pd[6:5] = 0;
assign io_pd[26:23] = 0;
assign io_pd[29:28] = 0;
assign io_pd[33:31] = 0;
assign io_pd[0] = 1'b1;
assign io_pd[42] = 0;

assign io_cs[4:1] = ~io_oe[3:0];
assign io_cs[24] = 1'b1;
assign io_cs[27] = 1'b1;
assign io_cs[28] = 0;
assign io_cs[29] = 1'b1;
assign io_cs[30] = 1'b1;
assign io_cs[41:34] = ~PORTC_DDR;
assign io_cs[23:5] = 0;
assign io_cs[26:25] = 0;
assign io_cs[33:31] = 0;
assign io_cs[0] = 0;
assign io_cs[42] = 0;

reg do_sr_programming;
always @(posedge clk_i) do_sr_programming <= io_in[42];

wire [11:0] dac_raw;
assign dac = rst_n ? 12'hFFF - dac_raw : 0;

qcpu qcpu(
	.clk(clk_i),
	.rst_n(rst_n),
	.CS_ROM(CS_ROM),
	.SCLK_ROM(SCLK_ROM),
	.ROM_DO(ROM_DO),
	.ROM_DI(io_in[4:1]),
	.ROM_OEB(ROM_OEB),
	.ROM_spi_mode(ROM_spi_mode),
	.PORTA_DDR(PORTA_DDR),
	.PORTB_DDR(PORTB_DDR),
	.PORTC_DDR(PORTC_DDR),
	.PORTA(PORTA),
	.PORTB(PORTB),
	.PORTC(PORTC),
	.PINA(io_in[14:7]),
	.PINB(io_in[22:15]),
	.PINC({io_in[27], io_in[40:34]}),
	.RAM_we(sram_gwe),
	.RAM_addr(sram_addr),
	.RAM_in(sram_in),
	.RAM_out(sram_out),
	.txd(txd),
	.rxd(io_in[24]),
	.spi_sclk(spi_sclk),
	.spi_do(spi_do),
	.spi_di(io_in[27]),
	.M1(M1),
	.pause(io_in[30]),
	.pwm(pwm),
	.toggle(toggle),
	.intb(io_in[29]),
	.do_sr_programming(do_sr_programming),
	.dac(dac_raw)
);

endmodule

`default_nettype wire
