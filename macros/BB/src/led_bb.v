`default_nettype none
module led_bb(
	input clk_i,
	input rst_n,
	input [1:0] which,
	output reg [2:0] state,
	output lr,
	output wval,
	output reg [4:0] pointer,
	output [31:0] leds
);

reg tape [31:0];
assign leds = {tape[0], tape[1], tape[2], tape[3], tape[4], tape[5], tape[6], tape[7], tape[8], tape[9], tape[10], tape[11], tape[12], tape[13],
tape[14], tape[15], tape[16], tape[17], tape[18], tape[19], tape[20], tape[21], tape[22], tape[23], tape[24], tape[25], tape[26], tape[27], tape[28], tape[29], tape[30], tape[31]};
wire taper = tape[pointer];

localparam LEFT = 0;
localparam RIGHT = 1;
localparam S_A = 0;
localparam S_B = 1;
localparam S_C = 2;
localparam S_D = 3;
localparam S_E = 4;
localparam S_F = 5;
localparam S_G = 6;
localparam HLT = 7;

reg val;
reg dir;
reg [2:0] next_state;
always @(*) begin
	if(which == 2'b01) begin
		//https://bbchallenge.org/1RB0LD_1LC1RC_1LA0RC_---0LE_0RB1LD
		case(state)
			S_A: begin
				val = !taper;
				dir = !taper ? RIGHT : LEFT;
				next_state = !taper ? S_B : S_D;
			end
			S_B: begin
				val = 1;
				dir = !taper ? LEFT : RIGHT;
				next_state = S_C;
			end
			S_C: begin
				val = !taper;
				dir = !taper ? LEFT : RIGHT;
				next_state = !taper ? S_A : S_C;
			end
			S_D: begin
				val = 0;
				dir = LEFT;
				next_state = S_E;
			end
			S_E: begin
				val = taper;
				dir = !taper ? RIGHT : LEFT;
				next_state = !taper ? S_B : S_D;
			end
			default: begin
				val = 0;
				dir = LEFT;
				next_state = S_A;
			end
		endcase
	end else if(which == 2'b00) begin
		//https://bbchallenge.org/1RB0RB_1LC1RA_1LD0LC_0RA0LD
		case(state)
			S_A: begin
				val = !taper;
				dir = RIGHT;
				next_state = S_B;
			end
			S_B: begin
				val = 1;
				dir = !taper ? LEFT : RIGHT;
				next_state = !taper ? S_C : S_A;
			end
			S_C: begin
				val = !taper;
				dir = LEFT;
				next_state = !taper ? S_D : S_C;
			end
			S_D: begin
				val = 0;
				dir = !taper ? RIGHT : LEFT;
				next_state = !taper ? S_A : S_D;
			end
			default: begin
				val = 0;
				dir = LEFT;
				next_state = S_A;
			end
		endcase
	end else if(which == 2'b10) begin
		//https://bbchallenge.org/1LC0LA_---0LC_0RD1LA_1LB1RE_1RD0RE
		case(state)
			S_A: begin
				val = !taper;
				dir = LEFT;
				next_state = !taper ? S_C : S_A;
			end
			S_B: begin
				val = 0;
				dir = LEFT;
				next_state = S_C;
			end
			S_C: begin
				val = taper;
				dir = !taper ? RIGHT : LEFT;
				next_state = !taper ? S_D : S_A;
			end
			S_D: begin
				val = 1;
				dir = !taper ? LEFT : RIGHT;
				next_state = !taper ? S_B : S_E;
			end
			S_E: begin
				val = !taper;
				dir = RIGHT;
				next_state = !taper ? S_D : HLT;
			end
			default: begin
				val = 0;
				dir = LEFT;
				next_state = S_A;
			end
		endcase
	end else if(which == 2'b11) begin
		//https://bbchallenge.org/1RB1RA_1RC1RZ_1LD0RF_1RA0LE_0LD1RC_1RA0RE
		case(state)
			S_A: begin
				val = 1;
				dir = RIGHT;
				next_state = !taper ? S_B : S_A;
			end
			S_B: begin
				val = 1;
				dir = RIGHT;
				next_state = !taper ? S_C : HLT;
			end
			S_C: begin
				val = !taper;
				dir = !taper ? LEFT : RIGHT;
				next_state = !taper ? S_D : S_F;
			end
			S_D: begin
				val = !taper;
				dir = !taper ? RIGHT : LEFT;
				next_state = !taper ? S_A : S_E;
			end
			S_E: begin
				val = taper;
				dir = !taper ? LEFT : RIGHT;
				next_state = !taper ? S_D : S_C;
			end
			S_F: begin
				val = !taper;
				dir = RIGHT;
				next_state = !taper ? S_A : S_E;
			end
			default: begin
				val = 0;
				dir = LEFT;
				next_state = S_A;
			end
		endcase
	end
end
//https://bbchallenge.org/1RB0RB_1LC1RA_1LD0LC_0RA0LD
assign lr = dir;
assign wval = val;

always @(posedge clk_i) begin
	if(!rst_n) begin
		tape[0] <= 0;
		tape[1] <= 0;
		tape[2] <= 0;
		tape[3] <= 0;
		tape[4] <= 0;
		tape[5] <= 0;
		tape[6] <= 0;
		tape[7] <= 0;
		tape[8] <= 0;
		tape[9] <= 0;
		tape[10] <= 0;
		tape[11] <= 0;
		tape[12] <= 0;
		tape[13] <= 0;
		tape[14] <= 0;
		tape[15] <= 0;
		tape[16] <= 0;
		tape[17] <= 0;
		tape[18] <= 0;
		tape[19] <= 0;
		tape[20] <= 0;
		tape[21] <= 0;
		tape[22] <= 0;
		tape[23] <= 0;
		tape[24] <= 0;
		tape[25] <= 0;
		tape[26] <= 0;
		tape[27] <= 0;
		tape[28] <= 0;
		tape[29] <= 0;
		tape[30] <= 0;
		tape[31] <= 0;
		pointer <= which == 2'b10 ? 12 : (which == 2'b11 ? 9 : (which == 2'b00 ? 3 : 15));
		state <= S_A;
	end else if(state != HLT) begin
		tape[pointer] <= val;
		if(dir == RIGHT) pointer <= pointer + 1;
		else pointer <= pointer - 1;
		state <= next_state;
	end
end

endmodule
`default_nettype wire
