`default_nettype none
module rule(
	input clk_i,
	input rst_n,
	input latched,
	input randomize,
	input looping,
	output [31:0] leds,
	input [7:0] rulestr
);

reg [31:0] lfsr;
always @(posedge clk_i) begin
	if(lfsr == 0 || !latched) lfsr <= 32'h39AA0F0F;
	else if(!rst_n) begin
		lfsr <= {lfsr[30:0], lfsr[31] ^ lfsr[29] ^ lfsr[25] ^ lfsr[24]};
	end
end

reg tape [31:0];
wire [31:0] leds_r = {tape[31], tape[30], tape[29], tape[28], tape[27], tape[26], tape[25], tape[24], tape[23], tape[22], tape[21], tape[20], tape[19], tape[18],
tape[17], tape[16], tape[15], tape[14], tape[13], tape[12], tape[11], tape[10], tape[9], tape[8], tape[7], tape[6], tape[5], tape[4], tape[3], tape[2], tape[1], tape[0]};
reg [31:0] leds_latched;
assign leds = latched ? leds_latched : leds_r;

reg [4:0] pointer;
wire [2:0] read = pointer == 0 ? {tape[31] & looping, tape[0], tape[1]} : (pointer == 31 ? {tape[30], tape[31], tape[0] & looping} : {tape[pointer - 1], tape[pointer], tape[pointer + 1]});

reg nextbit;
always @(*) begin
	case(read)
		0: nextbit = rulestr[0];
		1: nextbit = rulestr[1];
		2: nextbit = rulestr[2];
		3: nextbit = rulestr[3];
		4: nextbit = rulestr[4];
		5: nextbit = rulestr[5];
		6: nextbit = rulestr[6];
		7: nextbit = rulestr[7];
	endcase
end

always @(posedge clk_i) begin
	if(!rst_n) begin
		tape[0] <= lfsr[0] & randomize;
		tape[1] <= lfsr[1] & randomize;
		tape[2] <= lfsr[2] & randomize;
		tape[3] <= lfsr[3] & randomize;
		tape[4] <= lfsr[4] & randomize;
		tape[5] <= lfsr[5] & randomize;
		tape[6] <= lfsr[6] & randomize;
		tape[7] <= lfsr[7] & randomize;
		tape[8] <= lfsr[8] & randomize;
		tape[9] <= lfsr[9] & randomize;
		tape[10] <= lfsr[10] & randomize;
		tape[11] <= lfsr[11] & randomize;
		tape[12] <= lfsr[12] & randomize;
		tape[13] <= lfsr[13] & randomize;
		tape[14] <= lfsr[14] & randomize;
		tape[15] <= lfsr[15] & randomize;
		tape[16] <= lfsr[16] | (~randomize);
		tape[17] <= lfsr[17] & randomize;
		tape[18] <= lfsr[18] & randomize;
		tape[19] <= lfsr[19] & randomize;
		tape[20] <= lfsr[20] & randomize;
		tape[21] <= lfsr[21] & randomize;
		tape[22] <= lfsr[22] & randomize;
		tape[23] <= lfsr[23] & randomize;
		tape[24] <= lfsr[24] & randomize;
		tape[25] <= lfsr[25] & randomize;
		tape[26] <= lfsr[26] & randomize;
		tape[27] <= lfsr[27] & randomize;
		tape[28] <= lfsr[28] & randomize;
		tape[29] <= lfsr[29] & randomize;
		tape[30] <= lfsr[30] & randomize;
		tape[31] <= lfsr[31] & randomize;
		pointer <= 0;
		leds_latched <= leds_r;
	end else begin
		pointer <= pointer + 1;
		if(pointer == 0) leds_latched <= leds_r;
		tape[pointer] <= nextbit;
	end
end

endmodule
`default_nettype wire
