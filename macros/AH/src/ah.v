`default_nettype none
module ah(
`ifdef USE_POWER_PINS
    inout wire VSS,
    inout wire VDD,
`endif
    input clk_i,
    input rst_override_n,
    
    input [3:0] io_in,
    output [11:0] io_out
);
wire rst_n = rst_override_n && io_in[0];
wire csb = io_in[1];
wire sclk = io_in[2];
wire sdi = io_in[3];
wire sdo;
reg halted;
reg overflow;
reg overflow_on_c;
assign io_out[0] = sdo;
assign io_out[1] = halted;
assign io_out[2] = overflow;
assign io_out[3] = overflow_on_c;
reg [63:0] steps;

//Make this as large as possible (and preferably a multiple of 8)
localparam bits = 256;
reg [bits-1:0] h;
reg [15:0] c;
assign io_out[11:4] = h[7:0];

//SPI command engine
reg [7:0] command;
reg sclk_l;
reg csb_l;
reg last_sclk;
reg sdi_l;
reg cmd_start_del;
wire sclk_rising_edge = sclk_l && !last_sclk;
wire sclk_falling_edge = !sclk_l && last_sclk;

wire [15:0] next_c = h[0] ? (c - 1) : (c + 2);
wire [bits-2:0] h_rsh = h[bits-1:1];
assign sdo = command[1] ? (command[2] ? steps[0] : c[0]) : h[0];

always @(posedge clk_i) begin
    sclk_l <= sclk;
    csb_l <= csb;
    last_sclk <= sclk_l;
    sdi_l <= sdi;
    if(csb_l) command <= 0;
    if(!rst_n) begin
        h <= 8;
        c <= 0;
        halted <= 0;
        overflow <= 0;
        overflow_on_c <= 0;
        steps <= 0;
    end else begin
        if(!halted && csb_l) begin
            if(next_c == 16'hFFFF) begin
                halted <= 1'b1;
            end else if(c >= 16'hFFF0) begin
                halted <= 1'b1;
                overflow_on_c <= 1'b1;
            end else if(h[bits-1]) begin
                halted <= 1'b1;
                overflow <= 1'b1;
            end else begin
                c <= next_c;
                h <= h + {1'b0, h_rsh};
                steps <= steps + 1;
            end
        end
        if(!csb_l) begin
            if(!command[7] && sclk_rising_edge) begin
                command <= {command[6:0], sdi_l};
                if(command[6] == 1'b1) cmd_start_del <= 0;
            end
            if(sclk_falling_edge) cmd_start_del <= 1'b1;
            if(command == 8'h80 && sclk_falling_edge && cmd_start_del) begin
                h <= {h[0], h_rsh};
            end
            if(command == 8'h81 && sclk_rising_edge) begin
                h <= {sdi_l, h_rsh};
            end
            if(command == 8'h82 && sclk_falling_edge && cmd_start_del) begin
                c <= {c[0], c[15:1]};
            end
            if(command == 8'h83 && sclk_rising_edge) begin
                c <= {sdi_l, c[15:1]};
            end
            if(command == 8'h84 && sclk_rising_edge) begin
                halted <= 0;
                overflow <= 0;
                overflow_on_c <= 0;
                steps <= 0;
            end
            if(command == 8'h86 && sclk_falling_edge && cmd_start_del) begin
                steps <= {steps[0], steps[63:1]};
            end
        end
    end
end

endmodule
`default_nettype wire
