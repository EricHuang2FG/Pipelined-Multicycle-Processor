// synopsys translate_off
`timescale 1 ps / 1 ps
// synopsys translate_on
module register #(parameter WIDTH = 8, parameter [WIDTH - 1:0] RESET_VAL = 0) (
	input wire aclr,
	input wire clock,
	input wire [WIDTH - 1:0] data,
	input wire enable,
	output reg [WIDTH - 1:0] q
);
	always @(posedge clock, posedge aclr) begin
		if (aclr)
			q <= RESET_VAL;
		else if (enable)
			q <= data;
	end

endmodule
