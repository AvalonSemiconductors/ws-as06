`default_nettype none
module wrapped_as2650(
`ifdef USE_POWER_PINS
	inout wire VSS,
	inout wire VDD,
`endif
	input clk_i,
	input rst_override_n,
	
	input [45:0] io_in,
	output [45:0] io_out,
	output [45:0] io_oe,
	
	output [8:0] ram_addr,
	output [7:0] ram_d,
	output [15:0] ram_we,
	input [127:0] ram_q,
	
	output [11:0] dac
);

wire rst_n = rst_override_n && io_in[0];

wire [7:0] full_io_addr;
wire [1:0] device_addr = full_io_addr[7:6];
wire [5:0] reg_addr = full_io_addr[5:0];
wire [7:0] bus_data_out;
wire [15:0] requested_addr;
wire [15:0] addr_latched;
wire [7:0] bus_out;
assign ram_d = bus_out;
wire OEb;
wire WEb;
wire IOC;
wire IOD;
wire flag;
wire bus_dir;
wire bus_cyc;
wire io_bus_we;
wire bus_we_gpios = io_bus_we && device_addr == 0;
wire bus_we_timers = io_bus_we && device_addr == 1;
wire bus_we_serial_ports = io_bus_we && device_addr == 2;
wire bus_we_sid = io_bus_we && device_addr == 3;

assign io_out[0] = 0;
assign io_oe[0] = 0;
assign io_out[1] = bus_dir;
assign io_oe[1] = 1'b1;
assign io_oe[12:5] = {8{~bus_dir}};
assign io_out[15] = OEb;
assign io_out[16] = WEb;
assign io_oe[16:13] = 4'hF;
assign io_out[2] = flag;
assign io_oe[2] = 1'b1;
assign io_out[4] = 0;
assign io_oe[4] = 0;
assign io_oe[3] = 1'b1;
assign io_out[18:17] = {IOC, IOD};
assign io_oe[18:17] = 2'b11;

wire TXD;
wire RXD;
wire [6:0] irqs;
wire [7:0] bus_data_serial_ports;
serial_ports serial_ports(
	.clk_i(clk_i),
	.rst(!rst_n),
	.TXD(TXD),
	.RXD(RXD),
	.io_in(io_in[37]),
	.io_out(io_out[37:35]),
	.io_oe(io_oe[37:35]),
	.addr(reg_addr),
	.data_in(bus_data_out),
	.data_out(bus_data_serial_ports),
	.bus_cyc(bus_cyc),
	.bus_we(bus_we_serial_ports),
	.irq3(irqs[3])
);

wire tmr0_o;
wire tmr1_o;
wire pwm0;
wire pwm1;
wire pwm2;
wire tmr0_clk;
wire tmr1_clk;
wire [7:0] bus_data_timers;
timers timers(
	.clk_i(clk_i),
	.rst(!rst_n),
	.addr(reg_addr),
	.data_in(bus_data_out),
	.data_out(bus_data_timers),
	.bus_cyc(bus_cyc),
	.bus_we(bus_we_timers),
	.irq1(irqs[1]),
	.irq2(irqs[2]),
	.irq5(irqs[4]),
	.tmr0_o(tmr0_o),
	.tmr1_o(tmr1_o),
	.pwm0(pwm0),
	.pwm1(pwm1),
	.pwm2(pwm2),
	.tmr0_clk(tmr0_clk),
	.tmr1_clk(tmr1_clk)
);

wire dac_mode;
wire [11:0] gpio_dac;
wire [7:0] bus_data_gpios;
gpios gpios(
	.io_in({io_in[45:38], io_in[34:19]}),
	.io_out({io_out[45:38], io_out[34:19]}),
	.io_oe({io_oe[45:38], io_oe[34:19]}),
	.clk_i(clk_i),
	.rst(!rst_n),
	.addr(reg_addr),
	.data_in(bus_data_out),
	.data_out(bus_data_gpios),
	.bus_cyc(bus_cyc),
	.bus_we(bus_we_gpios),
	.irq0(irqs[0]),
	.irq6(irqs[5]),
	.irq7(irqs[6]),
	.tmr0_o(tmr0_o),
	.tmr1_o(tmr1_o),
	.pwm0(pwm0),
	.pwm1(pwm1),
	.pwm2(pwm2),
	.tmr0_clk(tmr0_clk),
	.tmr1_clk(tmr1_clk),
	.TXD(TXD),
	.RXD(RXD),
	.DAC_clk(1'b0),
	.DAC_le(1'b1),
	.DAC_d(1'b0),
	.DAC_csb(1'b1),
	.dac(gpio_dac),
	.dac_mode(dac_mode)
);
assign dac = dac_mode ? 12'h000 : gpio_dac;

reg [7:0] bus_in_plexed;
always @(*) begin
	case(device_addr)
		default: bus_in_plexed = 8'h00;
		0: bus_in_plexed = bus_data_gpios;
		1: bus_in_plexed = bus_data_timers;
		2: bus_in_plexed = bus_data_serial_ports;
	endcase
end

wire [7:0] rom_bus_in;
boot_rom boot_rom(
	.clk_i(clk_i),
	.last_addr(addr_latched),
	.bus_out(rom_bus_in),
	.ram_start(0),
	.ram_end(8191),
	.cs_port(0)
);
wire cpu_hidden_rom_enable;
wire [3:0] ram_byte = addr_latched[3:0];
assign ram_addr = requested_addr[12:4];
reg [7:0] ram_bus_in;
always @(*) begin
	case(ram_byte)
		0: ram_bus_in = ram_q[7:0];
		1: ram_bus_in = ram_q[15:8];
		2: ram_bus_in = ram_q[23:16];
		3: ram_bus_in = ram_q[31:24];
		4: ram_bus_in = ram_q[39:32];
		5: ram_bus_in = ram_q[47:40];
		6: ram_bus_in = ram_q[55:48];
		7: ram_bus_in = ram_q[63:56];
		8: ram_bus_in = ram_q[71:64];
		9: ram_bus_in = ram_q[79:72];
		10: ram_bus_in = ram_q[87:80];
		11: ram_bus_in = ram_q[95:88];
		12: ram_bus_in = ram_q[103:96];
		13: ram_bus_in = ram_q[111:104];
		14: ram_bus_in = ram_q[119:112];
		15: ram_bus_in = ram_q[127:120];
	endcase
end
wire [7:0] bus_in = cpu_hidden_rom_enable ? rom_bus_in : ram_bus_in;
reg [15:0] ram_we_sel;
wire WE_ram;
assign ram_we = ram_we_sel & {16{WE_ram}};
always @(*) begin
	case(ram_byte)
		0: ram_we_sel = 1;
		1: ram_we_sel = 2;
		2: ram_we_sel = 4;
		3: ram_we_sel = 8;
		4: ram_we_sel = 16;
		5: ram_we_sel = 32;
		6: ram_we_sel = 64;
		7: ram_we_sel = 128;
		8: ram_we_sel = 256;
		9: ram_we_sel = 512;
		10: ram_we_sel = 1024;
		11: ram_we_sel = 2048;
		12: ram_we_sel = 4096;
		13: ram_we_sel = 8192;
		14: ram_we_sel = 16384;
		15: ram_we_sel = 32768;
	endcase
end

as2650 as2650(
	.clk_i(clk_i),
	.rst(!rst_n),
	.io_in(io_in[12:5]),
	.io_out(io_out[12:5]),
	.bus_in(bus_in),
	.bus_out(bus_out),
	.OEb(OEb),
	.WEb(WEb),
	.bus_dir(bus_dir),
	.IOC(IOC),
	.IOD(IOD),
	.irqs(irqs),
	.flag(flag),
	.sense(io_in[4]),
	.ext_io_addr(full_io_addr),
	.io_bus_cyc(bus_cyc),
	.io_bus_we(io_bus_we),
	.io_bus_out(bus_data_out),
	.io_bus_in(bus_in_plexed),
	.debug_psl(),
	.debug_psu(),
	.la_data_out(),
	.cpu_hidden_rom_enable(cpu_hidden_rom_enable),
	.requested_addr_o(requested_addr),
	.addr_latched_o(addr_latched),
	.WE_ram(WE_ram)
);

assign io_out[3] = tmr1_o;
assign io_out[13] = tmr0_o;
assign io_out[14] = WE_ram;

endmodule
`default_nettype wire
