`timescale 1 ps / 1 ps

module mux6to1 #(parameter WIDTH = 8) (
	input [WIDTH - 1:0] data0x, data1x, data2x, data3x, data4x, data5x,
	input [2:0] sel,
	output reg [WIDTH - 1:0] result
);
	always @(*) begin
		case (sel)
			3'b000: result <= data0x;
			3'b001: result <= data1x;
			3'b010: result <= data2x;
			3'b011: result <= data3x;
			3'b100: result <= data4x;
            3'b101: result <= data5x;
			default: result <= 0;
		endcase
	end
	
endmodule
