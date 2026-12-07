; =====================================================================
; vtest0_scalar: the original (scalar) instructions still work
; =====================================================================
;
; WHY THIS TEST EXISTS
;   Adding the vector unit changed parts of the datapath that the old
;   instructions also use. The biggest change was that R2 now gets its value
;   through a new multiplexer (R2Sel), which chooses between the
;   register file and R2 + 1. LOAD and STORE use R2 as their address,
;   so if R2Sel is wrong in their states, they're wrong. This test runs
;   every original instruction once, plus nop and stop, and uses no
;   vector instructions at all. If this test fails, the problem is in
;   the scalar part of the design.
;
; TEST RELIES ON
;   Reset clears K0-K3 to 00. The program uses that: for example,
;   "ori 5" gives K1 = 05 only because K1 starts at 00.
;
; STEPS
;   1. ori 5        K1 = 00 OR 05 = 05.
;   2. add k0,k1    K0 = 00 + 05 = 05.
;   3. add k0,k1    K0 = 05 + 05 = 0A.
;   4. shiftl k0,1  K0 = 0A shifted left by 1 = 14 (multiply by 2).
;   5. sub k2,k1    K2 = 00 - 05 = FB. FB is negative in 8-bit two's
;                   complement, so this sets N = 1.
;   6. bpz bad      "Branch if positive or zero". N = 1, so the branch
;                   must NOT be taken. Checks that BPZ reads N.
;   7. nand k3,k3   K3 = NOT(00 AND 00) = FF.
;   8. shiftr k3,3  K3 = FF shifted right by 3 = 1F.
;   9. nop          Must do nothing. Every register stays the same.
;  10. sub k1,k1    K1 = 05 - 05 = 00, which sets Z = 1.
;  11. bnz bad      "Branch if not zero". Z = 1, so it must NOT be taken.
;  12. bz good      "Branch if zero". Z = 1, so it MUST be taken.
;  13. (at "good")  ori 24 then shiftl k1,2 gives K1 = 18 x 4 = 60.
;  14. store k3,(k1)  mem[0x60] = K3 = 1F.
;  15. load k1,(k1)   K1 = mem[0x60] = 1F. The same register is used as
;                     the address and the destination. The address is
;                     read first, so this is allowed.
;  16. stop
;
; WRONG BRANCHES ARE FOUND BY
;   The line labelled "bad" clears K0 (sub k0,k0) and then stops.
;   The program only reaches "bad" if a branch goes the wrong way:
;     - bpz is wrongly taken in step 6, or
;     - bnz is wrongly taken in step 11, or
;     - bz is wrongly NOT taken in step 12 (the program then continues
;       into the "bad" line, which comes right after it).
;   In all three cases K0 ends as 00 instead of 14, so the testbench
;   reports a mismatch on k0. (In the bpz case, K3 also stays 00,
;   because steps 7 and 8 never run.)
;   Note: BPZ is only checked in its not-taken direction here.
;
; FAILURE MEANING
;   k0 wrong (00)  : a branch went the wrong way (see wrong branches found by).
;   k0 wrong (other): add or shiftl is broken.
;   k2 wrong       : sub is broken.
;   k3 wrong       : nand or shiftr is broken.
;   k1 = 60        : the load did not write K1 (load is broken).
;   k1 = 00        : the store wrote the wrong value or address, so the
;                    load read back 00.
;   any v register not 00000000: something wrote to the vector
;                    register file when it should not have.
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest0_scalar.exp)
;   k0: 14   k1: 1F   k2: FB   k3: 1F
;   v0..v3: 00000000 (no vector instructions are used)
;   mem[0x60] = 1F
; =====================================================================

	ori	5	; k1 = 05
	add	k0,k1	; k0 = 05
	add	k0,k1	; k0 = 0A
	shiftl	k0,1	; k0 = 14
	sub	k2,k1	; k2 = 0 - 5 = FB, N = 1
	bpz	bad	; N = 1, so this must NOT be taken
	nand	k3,k3	; k3 = NAND(0,0) = FF
	shiftr	k3,3	; k3 = 1F
	nop		; should do nothing
	sub	k1,k1	; k1 = 0, Z = 1
	bnz	bad	; Z = 1, so this must NOT be taken
	bz	good	; Z = 1, so this MUST be taken
bad	sub	k0,k0	; error marker: k0 = 0
	stop
good	ori	24	; k1 = 0x18
	shiftl	k1,2	; k1 = 0x60
	store	k3,(k1)	; mem[0x60] = 1F
	load	k1,(k1)	; k1 = mem[0x60] = 1F
	stop
