// ---------------------------------------------------------------------
// Copyright (c) 2007 by University of Toronto ECE 243 development team 
// ---------------------------------------------------------------------
//
// Major Functions:	a simple processor which operates basic mathematical
//					operations as follow:
//					(1)loading, (2)storing, (3)adding, (4)subtracting,
//					(5)shifting, (6)oring, (7)branch if zero,
//					(8)branch if not zero, (9)branch if positive zero
//					 
// Input(s):		1. KEY0(reset): clear all values from registers,
//									reset flags condition, and reset
//									control FSM
//					2. KEY1(clock): manual clock controls FSM and all
//									synchronous components at every
//									positive clock edge
//
//
// Output(s):		1. HEX Display: display registers value K3 to K1
//									in hexadecimal format
//
//					** For more details, please refer to the document
//					   provided with this implementation
//
// ---------------------------------------------------------------------

module pipeline (
	input wire [1:0] KEY,
	input wire [4:0] SW,
	output wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
	output reg [17:0] LEDR
);

	// ------------------------- Registers/Wires for Base Processor ------------------------ //
	wire	clock, reset;
	wire	IR1HighLd, IR1LowLd, S1Ld, S2Ld, S3Ld, S4Ld;
	wire	MemRead, MemWrite;
	wire	AddrFwdSel;
	wire	[2:0] MemDataFwdSel;
	wire	FlagWrite;
	wire	[1:0] ALU1, ALU3;
	wire	[2:0] ALUOp, ALU2;
	wire	RFWrite, RwSel;
	wire	PCSel, PCWrite;
	wire	R1Sel, R1B, R2Ld;
	wire	[1:0] R2B;
	wire	[7:0] PC_out, PC_in, PC1_out, PC2_out, PC3_out;
	wire	[7:0] RF_data1_out, RF_data2_out;
	wire	[1:0] reg1_in;
	wire	[7:0] R2_out, R1_out, R1_in, R2_in;
	wire	[7:0] ALU1_out, ALU2_out, ALU3_out, ALU_out, WBin_out;
	wire	[7:0] SE4_out, ZE5_out, ZE3_out;
	wire	[7:0] reg0, reg1, reg2, reg3;
	wire	[7:0] constant;
	wire	[7:0] Addr_in, MEMData_in, MEMData_out, MEMInstr_out;
	wire	N_in, Z_in;
	reg		N, Z;
	wire	[15:0] IR1_out, IR2_out, IR3_out, IR4_out;
	wire	[15:0] performance_counter;
	wire	halted; // i.e. control.v identifies that we have executed the STOP instruction

	// ------------------------- Registers/Wires for Vector Extension ------------------------ //
	wire	VRFWrite;
	wire	[1:0] VoutSel;
	wire	[31:0] VRF_data1_out, VRF_data2_out, X1_out, X2_out;
	wire	[7:0] T0_mux_out, T1_mux_out, T2_mux_out, T3_mux_out;
	wire	[7:0] T0_reg_out, T1_reg_out, T2_reg_out, T3_reg_out;
	wire	T0Ld, T1Ld, T2Ld, T3Ld;


	// ------------------------ Input Assignment ------------------------ //
	assign	clock = KEY[1];
	assign	reset =  ~KEY[0]; // KEY is active high


	// ------------------- DE2 compatible HEX display ------------------- //
	HEXs HEX_display(
		.in0(SW[2] ? 8'b0 : reg0),
		.in1(SW[2] ? performance_counter[15:8] : reg1), // upper byte of performance_counter
		.in2(SW[2] ? performance_counter[7:0] : reg2), // lower byte of performance_counter
		.in3(SW[2] ? 8'b0 : reg3),
		.selH(SW[2] | SW[0]), // when selH is high, it displays inputs on in1, in2 and in3
		.out0(HEX0),.out1(HEX1),.out2(HEX2),.out3(HEX3),
		.out4(HEX4),.out5(HEX5)
	);
	// ----------------- END DE2 compatible HEX display ----------------- //

	/*
	// ------------------- DE1 compatible HEX display ------------------- //
	chooseHEXs	HEX_display(
		.in0(reg0),.in1(reg1),.in2(reg2),.in3(reg3),
		.out0(HEX0),.out1(HEX1),.select(SW[1:0])
	);
	// turn other HEX display off
	assign HEX2 = 7'b1111111;
	assign HEX3 = 7'b1111111;
	assign HEX4 = 7'b1111111;
	assign HEX5 = 7'b1111111;
	assign HEX6 = 7'b1111111;
	assign HEX7 = 7'b1111111;
	// ----------------- END DE1 compatible HEX display ----------------- //
	*/

	// dual-port memory (for instruction memory and data memory)
	memory InstructionDataMem (
		.MemRead(MemRead),.wren(MemWrite),.clock(clock),
		.address(Addr_in),.data(MEMData_in),.q(MEMData_out),
		.address_pc(PC_out), .q_pc(MEMInstr_out)
	);


	// main ALU unit and WBin which registers its output
	ALU ALU (
		.in1(ALU1_out),.in2(ALU2_out),.out(ALU_out),
		.ALUOp(ALUOp),.N(N_in),.Z(Z_in)
	);


	// register files (RF and VRF)
	RF RF_block (
		.clock(clock),.reset(reset),.RFWrite(RFWrite),
		.dataw(WBin_out),.reg1(reg1_in),.reg2(IR2_out[5:4]),
		.regw(RwSel ? IR4_out[7:6] : 1),.data1(RF_data1_out),.data2(RF_data2_out),
		.r0(reg0),.r1(reg1),.r2(reg2),.r3(reg3)
	);

	VRF VRF_block (
		.clock(clock), .reset(reset), .VRFWrite(VRFWrite),
		.vdataw({T0_reg_out, T1_reg_out, T2_reg_out, T3_reg_out}),
		.vreg1(IR2_out[15:12]), .vreg2(IR2_out[11:8]), .vregw(IR4_out[15:12]),
		.vdata1(VRF_data1_out), .vdata2(VRF_data2_out)
	);


	// IR registers (IR1 high, IR1 low, IR2, IR3, IR4)
	register #(.WIDTH(8), .RESET_VAL(8'b10000001)) IR1_reg_low (
		.clock(clock),.aclr(reset),.enable(IR1LowLd),
		.data(MEMInstr_out),.q(IR1_out[7:0])
	); // defaulted to 1000 0001 which is the op-code for NOP

	register #(.WIDTH(8), .RESET_VAL(0)) IR1_reg_high (
		.clock(clock),.aclr(reset),.enable(IR1HighLd),
		.data(MEMInstr_out),.q(IR1_out[15:8])
	);

	register #(.WIDTH(16), .RESET_VAL(16'b0000000010000001)) IR2_reg (
		.clock(clock),.aclr(reset),.enable(S2Ld),
		.data(IR1_out),.q(IR2_out)
	); // 0000 0000 1000 0001 is the full 2-byte op-code for NOP

	register #(.WIDTH(16), .RESET_VAL(16'b0000000010000001)) IR3_reg (
		.clock(clock),.aclr(reset),.enable(S3Ld),
		.data(IR2_out),.q(IR3_out)
	);

	register #(.WIDTH(16), .RESET_VAL(16'b0000000010000001)) IR4_reg (
		.clock(clock),.aclr(reset),.enable(S4Ld),
		.data(IR3_out),.q(IR4_out)
	);


	// PC registers (PC, PC1, PC2, PC3)
	assign PC_in = PCSel ? PC_out + 1 : ALU_out;
	register #(.WIDTH(8), .RESET_VAL(0)) PC (
		.clock(clock),.aclr(reset),.enable(PCWrite),
		.data(PC_in),.q(PC_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) PC1 (
		.clock(clock),.aclr(reset),.enable(S1Ld),
		.data(PC_in),.q(PC1_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) PC2 (
		.clock(clock),.aclr(reset),.enable(S2Ld),
		.data(PC1_out),.q(PC2_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) PC3 (
		.clock(clock),.aclr(reset),.enable(S3Ld),
		.data(PC2_out),.q(PC3_out)
	);

	// R registers (scalar registers)
	register #(.WIDTH(8), .RESET_VAL(0)) R1 (
		.clock(clock),.aclr(reset),.enable(S3Ld),
		.data(R1_in),.q(R1_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) R2 (
		.clock(clock),.aclr(reset),.enable(R2Ld),
		.data(R2_in),.q(R2_out)
	); // controlled separately by R2Ld, whereas IR3, PC3, and R1 are all controlled by S3Ld


	// X registers (vector registers)
	register #(.WIDTH(32), .RESET_VAL(0)) X1 (
		.clock(clock), .aclr(reset), .enable(S3Ld),
		.data(VRF_data1_out), .q(X1_out)
	);

	register #(.WIDTH(32), .RESET_VAL(0)) X2 (
		.clock(clock), .aclr(reset), .enable(S3Ld),
		.data(VRF_data2_out), .q(X2_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) T0 (
		.clock(clock), .aclr(reset), .enable(T0Ld),
		.data(T0_mux_out), .q(T0_reg_out)
	);


	// T registers (temporary registers for vector components)
	register #(.WIDTH(8), .RESET_VAL(0)) T1 (
		.clock(clock), .aclr(reset), .enable(T1Ld),
		.data(T1_mux_out), .q(T1_reg_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) T2 (
		.clock(clock), .aclr(reset), .enable(T2Ld),
		.data(T2_mux_out), .q(T2_reg_out)
	);

	register #(.WIDTH(8), .RESET_VAL(0)) T3 (
		.clock(clock), .aclr(reset), .enable(T3Ld),
		.data(T3_mux_out), .q(T3_reg_out)
	);

	// write-back input register
	register #(.WIDTH(8), .RESET_VAL(0)) WBin_reg (
		.clock(clock),.aclr(reset),.enable(S4Ld),
		.data(ALU3_out),.q(WBin_out)
	);

	// performance counter
	register #(.WIDTH(16), .RESET_VAL(0)) counter (
		.clock(clock),.aclr(reset),.enable(~halted),
		.data(performance_counter + 1),.q(performance_counter)
	);

	// muxes for T registers
	mux3to1 #(.WIDTH(8)) T0_mux (
		.data0x(X1_out[31:24] + X2_out[31:24]), .data1x(MEMData_out),
		.data2x(X1_out[31:24] * X2_out[31:24]),
		.sel(VoutSel), .result(T0_mux_out)
	);

	mux3to1 #(.WIDTH(8)) T1_mux (
		.data0x(X1_out[23:16] + X2_out[23:16]), .data1x(MEMData_out),
		.data2x(X1_out[23:16] * X2_out[23:16]),
		.sel(VoutSel), .result(T1_mux_out)
	);

	mux3to1 #(.WIDTH(8)) T2_mux (
		.data0x(X1_out[15:8] + X2_out[15:8]), .data1x(MEMData_out),
		.data2x(X1_out[15:8] * X2_out[15:8]),
		.sel(VoutSel), .result(T2_mux_out)
	);

	mux3to1 #(.WIDTH(8)) T3_mux (
		.data0x(X1_out[7:0] + X2_out[7:0]), .data1x(MEMData_out),
		.data2x(X1_out[7:0] * X2_out[7:0]),
		.sel(VoutSel), .result(T3_mux_out)
	);

	// muxes for R registers
	mux2to1 #(.WIDTH(2)) R1Sel_mux (
		.data0x(IR2_out[7:6]),.data1x(constant[1:0]),
		.sel(R1Sel),.result(reg1_in)
	);

	mux2to1 #(.WIDTH(8)) R1_mux (
		.data0x(WBin_out),.data1x(RF_data1_out),
		.sel(R1B),.result(R1_in)
	);

	mux3to1 #(.WIDTH(8)) R2_mux (
		.data0x(WBin_out),.data1x(RF_data2_out),.data2x(Addr_in + 1),
		.sel(R2B), .result(R2_in)
	);

	// muxes for memory
	mux2to1 #(.WIDTH(8)) AddrFwd_mux (
		.data0x(R2_out),.data1x(WBin_out),
		.sel(AddrFwdSel),.result(Addr_in)
	);

	mux6to1 #(.WIDTH(8)) MemDataFwd_mux (
		.data0x(X1_out[31:24]), .data1x(X1_out[23:16]), .data2x(X1_out[15:8]), .data3x(X1_out[7:0]),
		.data4x(R1_out),.data5x(WBin_out),
		.sel(MemDataFwdSel),.result(MEMData_in)
	);


	// muxes to select ALU input
	mux3to1 #(.WIDTH(8)) ALU1_mux (
		.data0x(WBin_out),.data1x(PC3_out),.data2x(R1_out),
		.sel(ALU1),.result(ALU1_out)
	);

	mux5to1 #(.WIDTH(8)) ALU2_mux (
		.data0x(R2_out),.data1x(SE4_out),.data2x(ZE5_out),
		.data3x(ZE3_out),.data4x(WBin_out),.sel(ALU2),.result(ALU2_out)
	);

	mux3to1 #(.WIDTH(8)) ALU3_mux (
		.data0x(ALU_out),.data1x(MEMData_out),.data2x(IR3_out[15:8]),
		.sel(ALU3),.result(ALU3_out)
	); // IR3_out[15:8] bypasses the immediate movi


	// extended immediates
	sExtend #(.WIDTH(4)) SE4 (.in(IR3_out[7:4]),.out(SE4_out));
	zExtend #(.WIDTH(3)) ZE3 (.in(IR3_out[5:3]),.out(ZE3_out));
	zExtend #(.WIDTH(5)) ZE5 (.in(IR3_out[7:3]),.out(ZE5_out));

	always @(posedge clock, posedge reset) begin
		if (reset) begin
			N <= 0;
			Z <= 0;
		end
		else if (FlagWrite) begin
			N <= N_in;
			Z <= Z_in;
		end
	end

	// ------------------------ Assign Constant 1 ----------------------- //
	assign constant = 1;

	// ------------------------- LEDs Indicator for Control Signals ------------------------- //
	always @(*) begin
		case({SW[4],SW[3]})
			2'b00:
				begin
					LEDR[9] = 0;
					LEDR[8] = PCWrite;
					LEDR[7] = AddrFwdSel;
					LEDR[6] = MemRead;
					LEDR[5] = MemWrite;
					LEDR[4] = IR1HighLd;
					LEDR[3] = R1Sel;
					LEDR[2] = R2Ld;
					LEDR[1] = IR1LowLd;
					LEDR[0] = S1Ld;
				end

			2'b01:
				begin
					LEDR[9] = ALU1;
					LEDR[8:6] = ALU2[2:0];
					LEDR[5:3] = ALUOp[2:0];
					LEDR[2] = S2Ld;
					LEDR[1] = RFWrite;
					LEDR[0] = RwSel;
				end

			2'b10:
				begin
					LEDR[9] = S3Ld;
					LEDR[8] = S4Ld;
					LEDR[7] = FlagWrite;
					LEDR[6:2] = constant[7:3];
					LEDR[1] = N;
					LEDR[0] = Z;
				end

			2'b11:
				begin
					LEDR[9:0] = 10'b0;
				end
		endcase
	end

endmodule
