module mux3to1 #(parameter WIDTH = 8) (
    input wire [WIDTH - 1:0] data0x, data1x, data2x,
    input wire [1:0] sel,
    output reg [WIDTH - 1:0] result
);
    always @(*) begin
        case (sel)
            2'b00: result = data0x;
            2'b01: result = data1x;
            2'b10: result = data2x;
            default:
                result = data0x;
        endcase
    end

endmodule
