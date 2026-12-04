`default_nettype none

module cpurv32(
	input clk_i,
	input rst_n,
	
	input IRQn,
	input NMIn,
	output ALE,
	
	output OEb,
	output WEb_lo,
	output WEb_hi,
	output [15:0] A_o,
	output reg MLn,
	
	output [15:0] D_o,
	input [15:0] D_i,
	output D_oe,
	
	output reg [3:0] port_val,
	output reg [3:0] port_dir,
	input [3:0] port_in,
	output TXD,
	input RXD,
	
	output reg [11:0] dac
);

reg nmi_edge;
reg irqn_sync;
reg nmin_sync;
reg nmi_pending;
reg breakpoint_trigger;
reg instret_suppress;
wire nmi_edge_detect = !nmin_sync && !nmi_edge;

reg [1:0] mem_state;
reg [1:0] io_size;
reg [31:0] mem_buffer;
reg [4:0] writeback_loc;
reg [31:0] addr_buffer;
reg mem_type;
reg mem_extend;
reg ifetch;
reg [28:0] reservation_slot;
reg [15:0] addr_hi_latch;
reg just_reset;

reg [31:0] ireg;
reg i_ignore;
wire isALUreg = ireg[6:0] == 7'b0110011;
wire isALUimm = ireg[6:0] == 7'b0010011;
wire isBranch = ireg[6:0] == 7'b1100011;
wire isJALR   = ireg[6:0] == 7'b1100111;
wire isJAL    = ireg[6:0] == 7'b1101111;
wire isAUIPC  = ireg[6:0] == 7'b0010111;
wire isLUI    = ireg[6:0] == 7'b0110111;
wire isLoad   = ireg[6:0] == 7'b0000011;
wire isStore  = ireg[6:0] == 7'b0100011;
wire isSYSTEM = ireg[6:0] == 7'b1110011;
wire isAtomic = ireg[6:0] == 7'b0101111;

wire [4:0] rs1Id  = ireg[19:15];
wire [4:0] rs2Id  = ireg[24:20];
wire [4:0] rdId   = ireg[11:7];
wire [2:0] funct3 = ireg[14:12];
wire [4:0] funct5 = ireg[31:27];
wire [6:0] funct7 = ireg[31:25];
wire [11:0] func12 = ireg[31:20];
wire [31:0] Uimm = {ireg[31], ireg[30:12], 12'h000};
wire [31:0] Iimm = {{21{ireg[31]}}, ireg[30:20]};
wire [31:0] Simm = {{21{ireg[31]}}, ireg[30:25], ireg[11:7]};
wire [31:0] Bimm = {{20{ireg[31]}}, ireg[7], ireg[30:25], ireg[11:8], 1'b0};
wire [31:0] Jimm = {{12{ireg[31]}}, ireg[19:12], ireg[20], ireg[30:21], 1'b0};

wire isLoadOrLoadReserved = isLoad || (isAtomic && funct5 == 2);

reg [31:0] PC;
reg [31:0] prev_PC;
wire [31:0] PC_next = PC + 32'h4;
wire [31:0] PC_jmp = prev_PC + (isJAL ? Jimm : Bimm);
reg [31:0] regs [31:0];
wire [31:0] rs1 = regs[rs1Id];
wire [31:0] rs2 = regs[rs2Id];

`ifdef SIM
wire [31:0] zero = regs[0];
wire [31:0] ra = regs[1];
wire [31:0] sp = regs[2];
wire [31:0] gp = regs[3];
wire [31:0] tp = regs[4];
wire [31:0] t0 = regs[5];
wire [31:0] t1 = regs[6];
wire [31:0] t2 = regs[7];
wire [31:0] s0 = regs[8];
wire [31:0] s1 = regs[9];
wire [31:0] a0 = regs[10];
wire [31:0] a1 = regs[11];
wire [31:0] a2 = regs[12];
wire [31:0] a3 = regs[13];
wire [31:0] a4 = regs[14];
wire [31:0] a5 = regs[15];
wire [31:0] a6 = regs[16];
wire [31:0] a7 = regs[17];

wire [31:0] x0 = regs[0];
wire [31:0] x1 = regs[1];
wire [31:0] x2 = regs[2];
wire [31:0] x3 = regs[3];
wire [31:0] x4 = regs[4];
wire [31:0] x5 = regs[5];
wire [31:0] x6 = regs[6];
wire [31:0] x7 = regs[7];
wire [31:0] x8 = regs[8];
wire [31:0] x9 = regs[9];
wire [31:0] x10 = regs[10];
wire [31:0] x11 = regs[11];
wire [31:0] x12 = regs[12];
wire [31:0] x13 = regs[13];
wire [31:0] x14 = regs[14];
wire [31:0] x15 = regs[15];
wire [31:0] x16 = regs[16];
wire [31:0] x17 = regs[17];
wire [31:0] x18 = regs[18];
wire [31:0] x19 = regs[19];
wire [31:0] x20 = regs[20];
wire [31:0] x21 = regs[21];
wire [31:0] x22 = regs[22];
wire [31:0] x23 = regs[23];
wire [31:0] x24 = regs[24];
wire [31:0] x25 = regs[25];
wire [31:0] x26 = regs[26];
wire [31:0] x27 = regs[27];
wire [31:0] x28 = regs[28];
wire [31:0] x29 = regs[29];
wire [31:0] x30 = regs[30];
wire [31:0] x31 = regs[31];
`endif

wire [31:0] aluIn1 = isJAL || isAUIPC ? prev_PC : (isAtomic ? mem_buffer : rs1);
wire [31:0] aluIn2 = isStore ? Simm : (isALUreg || isBranch || isAtomic ? rs2 : (isAUIPC ? Uimm : Iimm));
wire [31:0] XOR = aluIn1 ^ aluIn2;
//wire [31:0] plus = aluIn2 + aluIn1;
wire [31:0] plus;
adder adder(
	.a(aluIn2),
	.b(aluIn1),
	.o(plus)
);
wire EQ = XOR == 0;
//wire [32:0] minus = {1'b1, ~aluIn2} + {1'b0, aluIn1} + 33'b1;
wire [32:0] minus;
subtractor subtractor(
	.a({1'b1, ~aluIn2}),
	.b({1'b0, aluIn1}),
	.o(minus)
);
wire LT = minus[32];
wire LTS = (aluIn1[31] ^ aluIn2[31]) ? aluIn1[31] : minus[32];
wire [4:0] shift_amount = isALUreg ? rs2[4:0] : ireg[24:20];
wire m1s = (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010) && rs1[31];
wire m2s = (funct3 == 3'b000 || funct3 == 3'b001) && rs2[31];
wire [31:0] rs1_inv = (~rs1) + 1;
wire [31:0] rs2_inv = (~rs2) + 1;

reg [63:0] div_shifter;
reg [31:0] div_res;
reg [4:0] div_counter;
wire is_mul = !funct3[2];
wire is_div = !is_mul;

wire signed_div = funct3 == 3'b100 || funct3 == 3'b110;
wire res_sign = signed_div & (rs1[31] ^ rs2[31]);

wire muldiv_signed1 = is_div ? signed_div & rs1[31] : m1s;
wire muldiv_signed2 = is_div ? signed_div & rs2[31] : m2s;
wire [31:0] muldivi1 = muldiv_signed1 ? rs1_inv : rs1;
wire [31:0] muldivi2 = muldiv_signed2 ? rs2_inv : rs2;
wire [32:0] div_minus;
subtractor div_subtractor(
	.a({1'b1, div_shifter[62:31]}),
	.b({1'b0, ~muldivi2}),
	.o(div_minus)
);

wire [63:0] mul;
multiplier6 multiplier(
	.clk(clk_i),
	.rst(!rst_n),
	.a(muldivi1),
	.b(muldivi2),
	.o(mul)
);

wire [31:0] mod_res = div_shifter[63:32];
wire is_muldiv = funct7 == 1 && isALUreg;

wire [3:0] ALUsel = {is_muldiv, funct3};
wire [31:0] div_out = ALUsel == 12 || ALUsel == 13 ? div_res : mod_res;
wire [63:0] res_inv = (~(is_mul ? mul : {32'h0, div_out})) + 1;
wire [63:0] mul_res = m1s ^ m2s ? res_inv : mul;
//Using a trick where both left and right shifts may be implemented with a single barrel-shifter, by conditionally reversing the bit-order going both in and out of the shifter
wire [31:0] shifter_in = (funct3 == 3'b001) ? 
{aluIn1[0], aluIn1[1], aluIn1[2], aluIn1[3], aluIn1[4], aluIn1[5],
aluIn1[6], aluIn1[7], aluIn1[8], aluIn1[9], aluIn1[10], aluIn1[11], aluIn1[12],
aluIn1[13], aluIn1[14], aluIn1[15], aluIn1[16], aluIn1[17], aluIn1[18], aluIn1[19],
aluIn1[20], aluIn1[21], aluIn1[22], aluIn1[23], aluIn1[24], aluIn1[25],
aluIn1[26], aluIn1[27], aluIn1[28], aluIn1[29], aluIn1[30], aluIn1[31]}
 : aluIn1;
wire [31:0] shifter = $signed({funct7[5] & aluIn1[31], shifter_in}) >>> shift_amount;
//ALU function multiplexer
reg [31:0] ALUout;
always @(*) begin
	case(ALUsel)
		0: ALUout = (funct7[5] && ireg[5]) ? minus[31:0] : plus;
		1: ALUout = {shifter[0], shifter[1], shifter[2], shifter[3], shifter[4], shifter[5], shifter[6],
			shifter[7], shifter[8], shifter[9], shifter[10], shifter[11], shifter[12], shifter[13], shifter[14], shifter[15],
			shifter[16], shifter[17], shifter[18], shifter[19], shifter[20], shifter[21], shifter[22],
			shifter[23], shifter[24], shifter[25], shifter[26], shifter[27], shifter[28], shifter[29],
			shifter[30], shifter[31]};
		2: ALUout = {31'h0, LTS};
		3: ALUout = {31'h0, LT};
		4: ALUout = XOR;
		5: ALUout = shifter;
		6: ALUout = aluIn1 | aluIn2;
		7: ALUout = aluIn1 & aluIn2;
		8: ALUout = mul_res[31:0];
		9: ALUout = mul_res[63:32];
		10: ALUout = mul_res[63:32];
		11: ALUout = mul_res[63:32];
		12: ALUout = res_sign ? res_inv[31:0] : div_out;
		13: ALUout = div_out;
		14: ALUout = rs1[31] ? res_inv[31:0] : div_out;
		15: ALUout = div_out;
	endcase
end

//Control flow related logic
reg should_branch;
always @(*) begin
	case(funct3)
		0: should_branch = EQ;
		1: should_branch = !EQ;
		4: should_branch = LTS;
		5: should_branch = !LTS;
		6: should_branch = LT;
		7: should_branch = !LT;
		default: should_branch = 1'bx;
	endcase
end
wire [31:0] jump_PC = isJALR ? plus : PC_jmp;

//NMI
reg [31:0] mnscratch;
reg [31:0] mnepc;
reg NMIE;
reg [31:0] mnvec;

//INT
reg [31:0] mepc;
reg wfi;
reg mie;
reg mdt;
reg mpie;
reg mtie;
reg meie;
reg mtip;
reg meip;
reg [31:0] mscratch;
reg [3:0] mcause;
reg [31:0] mtvec;

//Peripherals
wire uart_hb;
wire uart_busy;
wire [7:0] uart_dout;
wire uart_parerr;
reg [15:0] uart_divisor;
reg uart_paren;
reg uart_partype;
reg [31:0] timer;
reg [31:0] timermatch;

//CSRs
reg [63:0] cycle;
reg [63:0] instret;
reg [37:0] rng;

reg uart_reloc;
reg O;
wire [11:0] csr_id = ireg[31:20];
wire [31:0] csr_wval_raw = funct3[2] ? {27'h0, rs1Id} : rs1;
wire csr_write_ignore = (funct3 == 2 || funct3 == 3) && rs1Id == 0;
wire csr_read_ignore = funct3 == 0 && rdId == 0;
wire csr_act = !i_ignore && isSYSTEM && funct3[1:0] != 0 && mem_state == 0;

reg [31:0] csr_rval;
always @(*) begin
	case(csr_id)
		default: csr_rval = 32'h00000000;
		12'hF11: csr_rval = 0; //mvendorid
		12'h301: csr_rval = 32'h00401101; //misa
		12'hF14: csr_rval = 0; //mhartid
		12'hF12: csr_rval = 32'h82500621; //marchid
		12'hF13: csr_rval = 32'h110; //mimpid, v1.1.0
		12'hFC5: csr_rval = 32'h52494843;
		12'hFC6: csr_rval = 32'h00002150;
		12'hFC7: csr_rval = rng[34:3];
		12'h740: csr_rval = mnscratch;
		12'h741: csr_rval = mnepc;
		12'h742: csr_rval = 32'h80000000; //mncause - always an interrupt on the NMI pin
		12'h744: csr_rval = {28'h0, NMIE, 3'b000};
		12'h745: csr_rval = mnvec;
		12'hB00: csr_rval = cycle[31:0];
		12'hB80: csr_rval = cycle[63:32];
		12'hB02: csr_rval = instret[31:0];
		12'hB82: csr_rval = instret[63:32];
		12'hC00: csr_rval = cycle[31:0];
		12'hC80: csr_rval = cycle[63:32];
		12'hC02: csr_rval = instret[31:0];
		12'hC82: csr_rval = instret[63:32];
		12'hBC0: csr_rval = {28'h0, port_dir};
		12'hBC1: csr_rval = {28'h0, (port_val & port_dir) | (port_in & ~port_dir)};
		12'hBC2: csr_rval = {29'h0, 1'b1, O, uart_reloc};
		12'hBC3: csr_rval = timer;
		12'hBC4: csr_rval = timermatch;
		12'hBC5: csr_rval = {20'h0, dac};
		12'h139: csr_rval = uart_busy ? 32'hFFFFFFFF : 32'h0;
		12'h140: csr_rval = uart_hb ? {uart_parerr, 23'h0, uart_dout} : 32'hFFFFFFFF;
		12'h142: csr_rval = {14'h0000, uart_partype, uart_paren, uart_divisor};
		12'h340: csr_rval = mscratch;
		12'h304: csr_rval = {20'h0, meie, 3'h0, mtie, 7'h00};
		12'h344: csr_rval = {20'h0, meip, 3'h0, mtip, 7'h00};
		12'h341: csr_rval = mepc;
		12'h300: csr_rval = {24'h0, mpie, 3'h0, mie, 3'h0};
		12'h305: csr_rval = mtvec;
		12'h342: csr_rval = {mcause[3], 28'h0, mcause[2:0]};
		12'h310: csr_rval = {21'h0, mdt, 10'h0};
	endcase
end

reg [31:0] csr_wval;
always @(*) begin
	case(funct3[1:0])
		default: csr_wval = 32'hxxxxxxxx;
		1: csr_wval = csr_wval_raw;
		2: csr_wval = csr_wval_raw | csr_rval;
		3: csr_wval = ~csr_wval_raw | csr_rval;
	endcase
end

reg reset_ALE;
reg ALE_post;
reg WEb_lo_post;
reg WEb_hi_post;
wire ALE_pre = addr_buffer[31:16] != addr_hi_latch && mem_state || reset_ALE;
assign ALE = ALE_pre && !ALE_post;
assign A_o = !ALE_pre ? {addr_buffer[15:1], 1'b0} : addr_buffer[31:16];
assign D_o = io_size == 0 ? {mem_buffer[7:0], mem_buffer[7:0]} : mem_buffer[15:0];
assign OEb = !(mem_state && !mem_type && rst_n);
assign D_oe = mem_state && mem_type;
wire WEb_lo_pre = rst_n && mem_state && mem_type && !ALE_pre && (!mem_type || io_size != 0 || !addr_buffer[0]);
wire WEb_hi_pre = rst_n && mem_state && mem_type && !ALE_pre && (!mem_type || io_size != 0 || addr_buffer[0]);
assign WEb_lo = !(WEb_lo_pre && WEb_lo_post);
assign WEb_hi = !(WEb_hi_pre && WEb_hi_post);
always @(negedge clk_i) begin
	ALE_post <= ALE_pre;
	WEb_lo_post <= WEb_lo_pre;
	WEb_hi_post <= WEb_hi_pre;
end

reg [31:0] rval;
always @(*) begin
	if(mem_state == 1) begin
		if(io_size == 0) begin
			rval[7:0] = addr_buffer[0] ? D_i[15:8] : D_i[7:0];
			if(mem_extend) rval[31:8] = {24{addr_buffer[0] ? D_i[15] : D_i[7]}};
			else rval[31:8] = 0;
		end else begin
			rval[15:0] = D_i;
			rval[31:16] = mem_extend ? {16{D_i[15]}} : 0;
		end
	end else begin
		rval = {D_i, mem_buffer[15:0]};
	end
end

reg [2:0] state;
localparam FETCH = 0;
localparam MUL = 1;
localparam DIV1 = 2;
localparam MULDIV2 = 3;
localparam ATOMIC = 5;

wire irq_check = mem_state == 1 && io_size == 3 && ifetch;

wire div_ge = !div_minus[32];

always @(posedge clk_i) begin
	regs[0] <= 0;
	nmi_edge <= (!nmin_sync) & rst_n;
	irqn_sync <= IRQn | (!rst_n);
	nmin_sync <= NMIn | (!rst_n);
	if(rst_n) begin
		timer <= timer + 1;
		cycle <= cycle + 1;
		if(timer >= timermatch) begin
			timer <= 0;
			mtip <= 1'b1;
		end
		if(nmi_edge_detect) nmi_pending <= 1'b1;
		if((!irqn_sync) && mie) meip <= 1'b1;
	end
	if(!rst_n) begin
		mem_state <= 2'b01;
		io_size <= 2'b11;
		addr_buffer <= 32'h0;
		state <= FETCH;
		mem_type <= 1'b0;
		ifetch <= 1'b1;
		ireg <= 0;
		mem_extend <= 0;
		i_ignore <= 1'b1;
		NMIE <= 0;
		cycle <= 0;
		instret <= 0;
		port_dir <= 4'h0;
		uart_divisor <= 88;
		uart_reloc <= 0;
		uart_paren <= 0;
		uart_partype <= 0;
		O <= 0;
		nmi_pending <= 0;
		mtie <= 0;
		meie <= 0;
		mtip <= 0;
		meip <= 0;
		wfi <= 0;
		mie <= 0;
		mdt <= 0;
		mpie <= 0;
		instret_suppress <= 0;
		breakpoint_trigger <= 0;
		timer <= 0;
		timermatch <= 32'hFFFFFFFF;
		MLn <= 1'b1;
		reset_ALE <= 0;
		just_reset <= 1'b1;
		addr_hi_latch <= 16'hFAFA;
		PC <= 0;
		prev_PC <= 0;
		port_val <= 0;
		mem_buffer <= 0;
		reservation_slot <= 0;
		div_shifter <= 0;
		div_res <= 0;
		div_counter <= 0;
		mnscratch <= 0;
		mnepc <= 0;
		mepc <= 0;
		dac <= 0;
	end else begin
		writeback_loc <= 0;
		if(ALE_pre) addr_hi_latch <= addr_buffer[31:16];
		//Handle irupt in first mem_state
		if(irq_check && nmi_pending && NMIE) begin
			nmi_pending <= 0;
			NMIE <= 0;
			mnepc <= PC;
			addr_buffer <= mnvec;
			PC <= mnvec;
			ifetch <= 0;
			state <= FETCH;
			wfi <= 0;
		end else if(irq_check && ((meip && meie && mie) || breakpoint_trigger || (mtip && mtie && mie)) && NMIE) begin
			mcause <= breakpoint_trigger ? 4'h4 : (mtip ? 4'hA : 4'h9);
			if(!breakpoint_trigger && mtip) mtip <= 0;
			if(!breakpoint_trigger && !mtip && meip) meip <= 0;
			breakpoint_trigger <= 0;
			mpie <= mie;
			mie <= 1'b0;
			mepc <= PC;
			addr_buffer <= mtvec;
			ifetch <= 0;
			state <= FETCH;
			PC <= mtvec;
			wfi <= 0;
		end else if(mem_state != 0) begin
			if(just_reset) begin
				reset_ALE <= 1'b1;
				just_reset <= 0;
			end else if(reset_ALE) reset_ALE <= 0;
			else if(addr_buffer[31:16] == addr_hi_latch) begin
				if(!ifetch || !wfi) begin
					mem_state <= mem_state == 1 ? (io_size[1] ? 2 : 0) : 0;
					addr_buffer <= addr_buffer + 2;
				end
				if(mem_type) begin
					if(mem_state == 1) mem_buffer <= {16'hxxxx, mem_buffer[31:16]};
				end else begin
					mem_buffer <= rval;
					if(ifetch) begin
						i_ignore <= 0;
						if(mem_state == 2) begin
							if(!instret_suppress) instret <= instret + 1;
							instret_suppress <= 0;
							PC <= PC_next;
							prev_PC <= PC;
							ireg <= rval;
						end
					end else if((isLoadOrLoadReserved && state == FETCH) || state == ATOMIC) begin
						div_res <= rval;
						writeback_loc <= rdId;
					end
					if((isLoadOrLoadReserved || isStore) && (mem_state == 2 || !io_size[1]) && !ifetch && i_ignore && state == FETCH) begin
						addr_buffer <= PC;
						ifetch <= 1'b1;
						mem_state <= 2'b01;
						io_size <= 2'b11;
						mem_type <= 1'b0;
					end
				end
				
			end
		end else begin
			case(state)
				FETCH: begin
					addr_buffer <= PC;
					ifetch <= 1'b1;
					mem_state <= 2'b01;
					io_size <= 2'b11;
					mem_type <= 1'b0;
					i_ignore <= 1'b1;
					MLn <= 1'b1;
					
					if(!i_ignore) begin
						if(isSYSTEM) begin
							if(funct3[1:0] != 0) begin
								//Ziscr
								div_res <= csr_rval;
								writeback_loc <= rdId;
								if(!csr_write_ignore) begin
									case(csr_id)
										default: begin
										`ifdef SIM
										$display("Invalid CSR write: %x", csr_id);
										`endif
										end
										12'h740: mnscratch <= csr_wval;
										12'h741: mnepc <= csr_wval;
										12'h744: NMIE <= NMIE | csr_wval[3];
										12'hBC0: port_dir <= csr_wval[3:0];
										12'hBC1: port_val <= csr_wval[3:0];
										12'h142: begin
											uart_divisor <= csr_wval[15:0];
											uart_paren <= csr_wval[16];
											uart_partype <= csr_wval[17];
										end
										12'hBC2: begin
											uart_reloc <= csr_wval[0];
											O <= csr_wval[1];
										end
										12'hBC3: timer <= csr_wval;
										12'hBC4: timermatch <= csr_wval;
										12'hBC5: dac <= csr_wval[11:0];
										12'h139: begin //Silence simulator warnings
										end
										12'hFC5: begin
										end
										12'hFC6: begin
										end
										12'h340: mscratch <= csr_wval;
										12'h304: begin
											mtie <= csr_wval[7];
											meie <= csr_wval[11];
										end
										12'h344: begin
											mtip <= csr_wval[7];
											meip <= csr_wval[11];
										end
										12'h341: mepc <= csr_wval;
										12'h300: begin
											mie <= csr_wval[3];
											mpie <= csr_wval[7];
										end
										12'h342: begin
											mcause[3] <= csr_wval[31];
											mcause[2:0] <= csr_wval[2:0];
										end
										12'h305: mtvec <= csr_wval;
										12'h310: mdt <= csr_wval[10];
										12'h745: mnvec <= csr_wval;
									endcase
								end
							end else if(funct3 == 0) begin
								//"SYSTEM"
								if(func12 == 12'h702) begin
									//MNRET
									NMIE <= 1'b1;
									PC <= mnepc;
									addr_buffer <= mnepc;
								end else if(func12 == 12'h105) begin
									//WFI
									wfi <= 1'b1;
									mie <= 1'b1;
								end else if(func12[7:0] == 8'h02) begin
									//MRET
									mie <= mpie;
									mpie <= 1'b1;
									PC <= mepc;
									addr_buffer <= mepc;
								end else if(func12 == 1) begin
									//EBREAK 3 breakpoint
									instret_suppress <= 1'b1;
									breakpoint_trigger <= 1'b1;
								end
							end
						end else if(is_muldiv) begin
							if(is_mul) begin
								state <= MULDIV2;
							end else begin
								div_counter <= 0;
								div_shifter <= {32'h0, muldivi1};
								div_res <= 0;
								state <= DIV1;
							end
							mem_state <= 0;
						end else if(isJAL || isJALR) begin
							writeback_loc <= rdId;
							div_res <= PC;
							PC <= jump_PC;
							addr_buffer <= jump_PC;
						end else if(isBranch) begin
							if(should_branch) begin
								PC <= PC_jmp;
								addr_buffer <= PC_jmp;
							end
						end else if(isLoad || (isAtomic && funct5 != 3)) begin
							mem_extend <= !funct3[2] | isAtomic;
							mem_state <= 2'b01;
							io_size <= funct3[1:0] == 0 ? 2'b00 : (funct3[1:0] == 1 ? 2'b01 : 2'b11);
							addr_buffer <= isAtomic ? rs1 : plus;
							mem_type <= 1'b0;
							ifetch <= 1'b0;
							if(isAtomic && funct5 == 2) reservation_slot <= rs1[31:3];
							if(isAtomic && funct5 != 2) begin
								state <= ATOMIC;
								MLn <= 0;
							end
						end else if(isStore || (isAtomic && funct5 == 3 && rs1[31:3] == reservation_slot)) begin
							mem_state <= 2'b01;
							io_size <= funct3[1:0] == 0 ? 2'b00 : (funct3[1:0] == 1 ? 2'b01 : 2'b11);
							addr_buffer <= isAtomic ? rs1 : plus;
							mem_buffer <= rs2;
							mem_type <= 1'b1;
							ifetch <= 1'b0;
						end else if(isLUI) begin
							writeback_loc <= rdId;
							div_res <= Uimm;
						end
						else if(isAUIPC) begin
							writeback_loc <= rdId;
							div_res <= plus;
						end
						else if(isALUreg || isALUimm) begin
							writeback_loc <= rdId;
							div_res <= ALUout;
						end
						if(isAtomic && funct5 == 3) begin
							div_res <= {31'h0, rs1[31:3] != reservation_slot};
							writeback_loc <= rdId;
						end
					end
				end
				DIV1: begin
					div_res <= {div_res[30:0], div_ge};
					if(div_ge) div_shifter <= {div_minus, div_shifter[30:0], 1'b0};
					else div_shifter <= {div_shifter[62:0], 1'b0};
					div_counter <= div_counter + 1;
					state <= div_counter == 31 ? MULDIV2 : DIV1;
				end
				MUL: begin
					state <= MULDIV2;
				end
				MULDIV2: begin
					div_res <= ALUout;
					writeback_loc <= rdId;
					state <= FETCH;
				end
				ATOMIC: begin
					case(funct5)
						default: mem_buffer <= rs2;
						0: mem_buffer <= plus;
						4: mem_buffer <= XOR;
						12: mem_buffer <= aluIn1 & aluIn2;
						8: mem_buffer <= aluIn1 | aluIn2;
						16: mem_buffer <= $signed(rs2) < $signed(mem_buffer) ? rs2 : mem_buffer;
						20: mem_buffer <= $signed(rs2) > $signed(mem_buffer) ? rs2 : mem_buffer;
						24: mem_buffer <= rs2 < mem_buffer ? rs2 : mem_buffer;
						28: mem_buffer <= rs2 > mem_buffer ? rs2 : mem_buffer;
					endcase
					mem_state <= 2'b01;
					io_size <= funct3[1:0] == 0 ? 2'b00 : (funct3[1:0] == 1 ? 2'b01 : 2'b11);
					addr_buffer <= rs1;
					mem_type <= 1'b1;
					ifetch <= 1'b0;
					state <= FETCH;
				end
			endcase
		end
		if(writeback_loc != 0) begin
			regs[writeback_loc] <= div_res;
		end
	end
end

always @(posedge clk_i) begin
	if(!rst_n) rng[0] <= 1'b1;
	else rng <= {rng[36:0], rng[37] ^ rng[36] ^ rng[32] ^ rng[31]};
end

rv_uart rv_uart(
	.clk(clk_i),
	.rst(!rst_n),
	.divisor(uart_divisor),
	.din(csr_wval[7:0]),
	.dout(uart_dout),
	.parerr(uart_parerr),
	.TX(TXD),
	.RX(RXD),
	.start(csr_act && csr_id == 12'h139 && !csr_write_ignore),
	.busy(uart_busy),
	.has_byte(uart_hb),
	.clr_hb(csr_act && csr_id == 12'h140 && !csr_read_ignore),
	.paren(uart_paren),
	.partype(uart_partype)
);

endmodule
