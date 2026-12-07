`timescale 1ns / 100ps
////////////////////////////////////////////////////////////////////////
// File: vector_tb.v
//
//  put test program (.mif.mem) into memory using the .do script. run processor
//   until it reaches the "stop" instruction
//      (IR == 0x01 while the FSM is in state c2), or until a timeout.
//   K0-K3 and V0-V3 are compared with the expected values in the
//      matching .exp file, given with +EXP=<file>.
//
// .exp file format (one hex value per line, // comments allowed):
//   k0, k1, k2, k3 (8-bit), then v0, v1, v2, v3 (32-bit, element 0 = top byte)
////////////////////////////////////////////////////////////////////////

module vector_tb;

	wire	[6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5; 
	wire	[17:0] LEDR;
	wire	[1:0] KEY;
	wire	[4:0] SW;

	reg reset;
	reg clock;

	multicycle DUT (
		SW, KEY, HEX0, HEX1, HEX2, HEX3,
		HEX4, HEX5, LEDR
	); // one instance of the processor

	assign KEY[1] = clock;      // your design uses KEY[1] as its clock
	assign KEY[0] = ~reset;     // KEY active low on board. board buttons are active-low, and multicycle.v inverts it back
	assign SW[4:0] = 5'b00000;  // switches all off

	parameter MAX_CYCLES = 2000;   // give up if stop isn't reached by then
	parameter STOP_OPCODE = 8'h01; // the stop instruction's byte
	parameter STATE_C2 = 5'd2;     // c2 = 2 in FSM.v

	reg [31:0] expected [0:7];     // 8 slots for the .exp values each with 32 bits
	reg [31:0] actual   [0:7];     // 8 slots for the real values each with 32 bits
	reg [1023:0] exp_file;
	integer cycles, i, errors;

	always #10 clock = ~clock; // flip the clock every 10 ns, so one cycle = 20 ns

	initial begin
		clock = 1'b0;
		reset = 1'b1; // start in reset
		errors = 0;

		// use the correct exp file
		if (!$value$plusargs("EXP=%s", exp_file)) begin
			$display("ERROR: no expected-values file given (use +EXP=<file>.exp)");
			$finish;
		end 
		for (i = 0; i < 8; i = i + 1) expected[i] = 32'hxxxxxxxx;
		$readmemh(exp_file, expected);

		#41 reset = 1'b0; // wait 41 ns to clear all registers and then start the processor

		// run until the stop instruction is reached
		cycles = 0;
		while (!(DUT.Control.state == STATE_C2 && DUT.IR == STOP_OPCODE) && cycles < MAX_CYCLES) begin
			@(posedge clock);
			cycles = cycles + 1;
		end
		@(negedge clock);

		if (cycles >= MAX_CYCLES) begin
			$display("FAIL: timed out after %0d cycles (stop was never reached), PC = %h", cycles, DUT.PCwire);
			errors = errors + 1;
		end

		actual[0] = DUT.RF_block.k0;
		actual[1] = DUT.RF_block.k1;
		actual[2] = DUT.RF_block.k2;
		actual[3] = DUT.RF_block.k3;
		actual[4] = DUT.VRF_block.v[0];
		actual[5] = DUT.VRF_block.v[1];
		actual[6] = DUT.VRF_block.v[2];
		actual[7] = DUT.VRF_block.v[3];

		for (i = 0; i < 4; i = i + 1) begin // check the k values
			if (actual[i][7:0] !== expected[i][7:0]) begin
				$display("  MISMATCH k%0d: got %h, expected %h", i, actual[i][7:0], expected[i][7:0]);
				errors = errors + 1;
			end
		end
		for (i = 4; i < 8; i = i + 1) begin // check the vector values
			if (actual[i] !== expected[i]) begin
				$display("  MISMATCH v%0d: got %h, expected %h", i - 4, actual[i], expected[i]);
				errors = errors + 1;
			end
		end

		// printing summary now
		$display("  k0=%h k1=%h k2=%h k3=%h", actual[0][7:0], actual[1][7:0], actual[2][7:0], actual[3][7:0]);
		$display("  v0=%h v1=%h v2=%h v3=%h", actual[4], actual[5], actual[6], actual[7]);
		$display("  cycles to stop = %0d, performance counter = %0d", cycles, DUT.performance_counter);
		if (errors == 0) 
			$display("PASS: %0s", exp_file);
		else
			$display("FAIL: %0s (%0d mismatches)", exp_file, errors);
		$finish;
	end

endmodule
