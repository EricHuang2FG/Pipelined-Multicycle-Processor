`timescale 1 ps / 1 ps

module mux2to1 #(parameter WIDTH = 8) (
    input wire [WIDTH - 1:0] data0x, data1x,
    input wire sel,
    output wire [WIDTH - 1:0] result
);
	assign result = sel ? data1x : data0x;

endmodule
