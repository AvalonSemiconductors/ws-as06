(* blackbox *)
module SP6TSRAM_512x128_16we(
`ifdef USE_POWER_PINS
	inout wire vss,
	inout wire vdd,
`endif
  input wire [8:0] a,
  input wire [127:0] d,
  input wire [15:0] we,
  input wire clk,
  output wire [127:0] q
);

  reg [127:0] mem [0:511];
  reg [8:0] a_latch;

  always @(posedge clk) begin
    a_latch <= a;
    if (we[0]) begin
      mem[a_latch][7:0] <= d[7:0];
    end
    if (we[1]) begin
      mem[a_latch][15:8] <= d[15:8];
    end
    if (we[2]) begin
      mem[a_latch][23:16] <= d[23:16];
    end
    if (we[3]) begin
      mem[a_latch][31:24] <= d[31:24];
    end
    if (we[4]) begin
      mem[a_latch][39:32] <= d[39:32];
    end
    if (we[5]) begin
      mem[a_latch][47:40] <= d[47:40];
    end
    if (we[6]) begin
      mem[a_latch][55:48] <= d[55:48];
    end
    if (we[7]) begin
      mem[a_latch][63:56] <= d[63:56];
    end
    if (we[8]) begin
      mem[a_latch][71:64] <= d[71:64];
    end
    if (we[9]) begin
      mem[a_latch][79:72] <= d[79:72];
    end
    if (we[10]) begin
      mem[a_latch][87:80] <= d[87:80];
    end
    if (we[11]) begin
      mem[a_latch][95:88] <= d[95:88];
    end
    if (we[12]) begin
      mem[a_latch][103:96] <= d[103:96];
    end
    if (we[13]) begin
      mem[a_latch][111:104] <= d[111:104];
    end
    if (we[14]) begin
      mem[a_latch][119:112] <= d[119:112];
    end
    if (we[15]) begin
      mem[a_latch][127:120] <= d[127:120];
    end
  end

  assign q = mem[a_latch];
endmodule
