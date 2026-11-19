`default_nettype none

module tb(
	input clk_i,
	input rst_n
);

`ifdef TRACE_ON
initial begin
	$dumpfile("tb.vcd");
	$dumpvars();
end
`endif

wire halted;
wire [25:0] step_counter;

reg [7:0] RAM [2047:0];
wire [7:0] test = RAM['h5AA];

wire [10:0] address;
wire [7:0] dout;
wire OEb;
wire [7:0] din = RAM[address] & {8{!OEb}};
wire WEb;
wire in_reset;
bb5 bb5(
	.clk_i(clk_i),
	.rst_n(rst_n),
	.halted(halted),
	.state(),
	.step_counter(step_counter),
	.in_reset(in_reset),
	.run_enable(1'b1),
	.enable_optim(1'b0),
	//Memory interface
	.address(address),
	.dout(dout),
	.din(din),
	.WEb(WEb),
	.OEb(OEb)
);
always @(negedge clk_i) begin
	if(!WEb) RAM[address] <= dout;
end

always @(posedge halted) begin
	$display("Halted at step %d", step_counter);
end

endmodule

`default_nettype wire
