`default_nettype none
module bb(
`ifdef USE_POWER_PINS
	inout wire VSS,
	inout wire VDD,
`endif
	input clk_i,
	input rst_override_n,
	
	input [13:0] io_in,
	output [45:0] io_out,
	output [45:0] io_oe,
	output [11:0] dac
);
wire rst_n = rst_override_n && io_in[0];
assign io_out[2:0] = 0;
assign io_oe[2:0] = 0;
wire [1:0] demo_sel = io_in[2:1];

wire bb5_in_reset;
wire bb5_halted;
wire [2:0] bb5_state;
wire [25:0] bb5_step_counter;
wire bb5_M1;
wire [10:0] bb5_address;
wire [7:0] bb5_dout;
wire bb5_WEb;
wire bb5_OEb;
bb5 bb5(
	.clk_i(clk_i),
	.rst_n(rst_n && demo_sel == 0),
	.run_enable(io_in[3]),
	.enable_optim(io_in[4]),
	.din(io_in[12:5]),

	.in_reset(bb5_in_reset),
	.halted(bb5_halted),
	.state(bb5_state),
	.step_counter(bb5_step_counter),
	.M1(bb5_M1),
	.address(bb5_address),
	.dout(bb5_dout),
	.WEb(bb5_WEb),
	.OEb(bb5_OEb)
);

wire [2:0] led_state;
wire led_lr;
wire led_wval;
wire [4:0] led_pointer;
wire [31:0] led_leds;
led_bb led_bb(
	.clk_i(clk_i),
	.rst_n(rst_n && (demo_sel == 1 || demo_sel == 3)),
	.which({demo_sel == 3, io_in[3]}),
	.state(led_state),
	.lr(led_lr),
	.wval(led_wval),
	.pointer(led_pointer),
	.leds(led_leds)
);

wire [31:0] rule_leds;
rule rule(
	.clk_i(clk_i),
	.rst_n(rst_n && demo_sel == 2),
	.latched(io_in[3]),
	.randomize(io_in[4]),
	.looping(io_in[5]),
	.rulestr(io_in[13:6]),
	.leds(rule_leds)
);

reg which;
always @(posedge clk_i) which <= rst_n ? !which : 0;

reg [42:0] io_out_sel;
reg [42:0] io_oe_sel;
reg [11:0] dac_sel;
always @(*) begin
	io_out_sel = 0;
	io_oe_sel = 0;
	dac_sel = 0;
	if(demo_sel == 0) begin
		io_out_sel = {which, which ? bb5_step_counter[25:13] : bb5_step_counter[12:0], bb5_state, bb5_halted, bb5_M1, bb5_in_reset, bb5_WEb, bb5_OEb, bb5_address, bb5_dout, 2'h0};
		io_oe_sel = {1'b1, 13'h1FFF, 3'h7, 16'hFFFF, {8{bb5_OEb}}, 2'h0};
		dac_sel = 0;
	end
	if(demo_sel == 1 || demo_sel == 3) begin
		io_out_sel = {led_leds, led_state, led_pointer, led_wval, led_lr, 1'b0};
		io_oe_sel = {32'hFFFFFFFF, 3'h7, 5'h1F, 2'b11, 1'b0};
		dac_sel = led_leds[11:0];
	end
	if(demo_sel == 2) begin
		io_out_sel = {rule_leds, 11'h0};
		io_oe_sel = {32'hFFFFFFFF, 11'h0};
		dac_sel = rule_leds[11:0];
	end
end
assign io_out[45:3] = io_out_sel;
assign io_oe[45:3] = io_oe_sel;
assign dac = 12'hFFF - dac_sel;

generate
for (genvar i=0; i<12; i++) begin : the_dac_extra_diodes
	(* keep *)
	gf180mcu_as_sc_mcu7t3v3__diode_2 dac_tie (
		`ifdef USE_POWER_PINS
		.VNW    (VDD),
		.VPW    (VSS),
		.VDD    (VDD),
		.VSS    (VSS),
		`endif
		.DIODE(dac[i])
	);
end
for (genvar i=0; i<14; i++) begin : the_input_extra_diodes
	(* keep *)
	gf180mcu_as_sc_mcu7t3v3__diode_2 io_in_tie (
		`ifdef USE_POWER_PINS
		.VNW    (VDD),
		.VPW    (VSS),
		.VDD    (VDD),
		.VSS    (VSS),
		`endif
		.DIODE(io_in[i])
	);
end
for (genvar i=0; i<46; i++) begin : the_io_diodes
	(* keep *)
	gf180mcu_as_sc_mcu7t3v3__diode_2 io_in_tie (
		`ifdef USE_POWER_PINS
		.VNW    (VDD),
		.VPW    (VSS),
		.VDD    (VDD),
		.VSS    (VSS),
		`endif
		.DIODE(io_in[i])
	);
	(* keep *)
	gf180mcu_as_sc_mcu7t3v3__diode_2 io_oe_tie (
		`ifdef USE_POWER_PINS
		.VNW    (VDD),
		.VPW    (VSS),
		.VDD    (VDD),
		.VSS    (VSS),
		`endif
		.DIODE(io_oe[i])
	);
end
endgenerate

endmodule
`default_nettype wire
