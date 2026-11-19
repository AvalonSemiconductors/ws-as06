`default_nettype none
module bb5(
	input clk_i,
	input rst_n,
	output reg in_reset,
	input run_enable,
	output halted,
	output reg [2:0] state,
	output reg [25:0] step_counter,
	input enable_optim,
	
	output M1,
	output [10:0] address,
	output [7:0] dout,
	input [7:0] din,
	output WEb,
	output OEb //OEb doubles as pin OE
);

localparam tape_len = 12289;
localparam log_tape_len = 14;
localparam LEFT = 0;
localparam RIGHT = 1;
localparam S_A = 0;
localparam S_B = 1;
localparam S_C = 2;
localparam S_D = 3;
localparam S_E = 4;
localparam HLT = 7;
localparam READ = 0;
localparam WRITE = 1;
localparam STEP = 2;

reg [log_tape_len-1:0] pointer;
reg [7:0] dlatch;
assign address = pointer >> 3;
reg [2:0] bit_idx = pointer[2:0];
wire taper = dlatch[bit_idx];
assign halted = state >= 5;
reg [1:0] step;

reg [7:0] bitmask;
always @(*) begin
	case(bit_idx)
		0: bitmask = 1;
		1: bitmask = 2;
		2: bitmask = 4;
		3: bitmask = 8;
		4: bitmask = 16;
		5: bitmask = 32;
		6: bitmask = 64;
		7: bitmask = 128;
	endcase
end
reg val;
assign dout = in_reset ? 0 : (((~bitmask) & dlatch) | (val ? bitmask : 0));
wire has_changed = dout != dlatch || !enable_optim;
wire is_w = step == WRITE;
assign OEb = is_w || halted || in_reset;
reg OEb_post;
always @(negedge clk_i) OEb_post <= is_w;
assign WEb = !(is_w && !OEb_post && has_changed);
assign M1 = step == STEP || (step == WRITE && !has_changed);

reg dir;
reg [2:0] next_state;
always @(*) begin
	case(state)
		S_A: begin
			val = 1;
			dir = !taper;
			next_state = !taper ? S_B : S_C;
		end
		S_B: begin
			val = 1;
			dir = 1;
			next_state = !taper ? S_C : S_B;
		end
		S_C: begin
			val = !taper;
			dir = !taper;
			next_state = !taper ? S_D : S_E;
		end
		S_D: begin
			val = 1;
			dir = 0;
			next_state = !taper ? S_A : S_D;
		end
		S_E: begin
			val = !taper;
			dir = !taper;
			next_state = !taper ? HLT : S_A;
		end
		default: begin
			val = 0;
			dir = 0;
			next_state = 0;
		end
	endcase
end

always @(posedge clk_i) begin
	if(!rst_n) begin
		pointer <= 0;
		state <= 0;
		step_counter <= 0;
		in_reset <= 1;
		step <= 0;
	end else if(in_reset) begin
		step[0] <= !step[0];
		if(step[0]) begin
			pointer <= pointer + 8;
			if(pointer == 14'h3FF8) begin
				in_reset <= 0;
				pointer <= 12243;
			end
		end
	end else if(!halted && run_enable) begin
		if(step == READ) begin
			step <= WRITE;
			dlatch <= din;
		end
		if(step == WRITE) begin
			step <= STEP;
		end
		if(M1) begin
			step <= READ;
			if(dir == RIGHT) pointer <= pointer + 1;
			else pointer <= pointer - 1;
			step_counter <= step_counter + 1;
			state <= next_state;
		end
	end
end

endmodule

`default_nettype wire
