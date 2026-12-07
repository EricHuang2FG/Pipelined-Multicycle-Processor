; =====================================================================
; vtest2_overflow: each byte overflows separately, and VADD keeps
;                  the Z/N flags unchanged
; =====================================================================
;
; WHY THIS TEST EXISTS
;   VADD must do four separate 8-bit additions. If the two 32-bit
;   registers are added as one number instead, the answer is still
;   correct when no byte overflows, so vtest1 would still pass. This
;   test uses numbers where bytes DO overflow, so a 32-bit add gives
;   a the wrong answer.
;
;   The handout lists flag updates (Z and N) for ADD, SUB, NAND, ORI
;   and SHIFT, but not for VADD, so VADD must not change the flags.
;   This test checks that too.
;
; THE DATA
;   mem[0x40..0x43] = 10 FF 80 7F   (vector A)
;   mem[0x44..0x47] = 20 01 80 01   (vector B)
;
; THE CORRECT SUM, ONE BYTE AT A TIME
;   element 0:  10 + 20 = 30
;   element 1:  FF + 01 = 100, keep the low 8 bits -> 00
;   element 2:  80 + 80 = 100, keep the low 8 bits -> 00
;   element 3:  7F + 01 = 80 (no overflow, but the top bit becomes 1)
;   Result: 30 00 00 80, so V0 = 30000080.
;
;   A 32-bit add would give 10FF807F + 20018001 = 31010080. The carries
;   from elements 1 and 2 would leak into the byte above them. Element
;   3 is the lowest byte, so carries move toward element 0.
;
; STEPS
;   1. sub k1,k1 / ori 16 / shiftl k1,2   K1 = 0x40.
;   2. vload v0,(k1)   V0 = 10FF807F.
;   3. ori 4           K1 = 0x40 OR 0x04 = 0x44. This works because
;                      bit 2 of 0x40 is 0, so OR acts like adding 4.
;   4. vload v1,(k1)   V1 = 20018001.
;   5. sub k1,k1       K1 = 00, so Z = 1 (and N = 0).
;   6. vadd v0,v1      V0 = 30000080. Z must STAY 1.
;   7. bz skip         Z is still 1, so this MUST be taken.
;   8. ori 31          ERROR MARKER. Only runs if bz was not taken.
;   9. (at "skip") sub k2,k2   K2 = 00.
;  10. ori 18 / shiftl k1,2    K1 = 18 x 4 = 0x48.
;  11. vstore v0,(k1)  mem[0x48..0x4B] = 30 00 00 80.
;  12. vload v3,(k1)   V3 = 30000080 (read back what was stored).
;  13. load k0,(k1)    K0 = mem[0x48] = 30.
;  14. stop
;
; VADD CHANGING THE FLAGS IS FOUND BY
;   If VADD wrongly updated the flags, Z would become 0 (the result is
;   not zero), bz would not be taken, and "ori 31" would run. Then:
;   K1 = 00 OR 31 = 1F, then OR 18 = 1F, then shifted left by 2 = 7C.
;   So K1 = 7C instead of 48 means "VADD changed the flags".
;   (Since K1 would then hold a different address, k0 and v3 would
;   most likely be wrong too.)
;
; FAILURE MEANS:
;   v0 = 31010080 : VADD adds as one 32-bit number instead of four
;                   separate 8-bit numbers.
;   v0 other wrong: VADD is broken in a different way (compare each
;                   byte with the sums above).
;   v1 wrong      : VLOAD is broken.
;   k1 = 7C       : VADD changed the Z flag.
;   v3 or k0 wrong, v0 right: VSTORE or the read-back is broken.
;   k3 or v2 not 00: something wrote a register it should not have
;                   (this program never uses K3 or V2).
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest2_overflow.exp)
;   k0: 30   k1: 48   k2: 00   k3: 00
;   v0: 30000080   v1: 20018001   v2: 00000000   v3: 30000080
;   mem[0x48..0x4B] = 30 00 00 80
; =====================================================================

	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	vload	v0,(k1)	; v0 = 10 FF 80 7F
	ori	4	; k1 = 0x44
	vload	v1,(k1)	; v1 = 20 01 80 01
	sub	k1,k1	; k1 = 0, sets Z = 1
	vadd	v0,v1	; v0 = 30 00 00 80, flags must stay Z = 1
	bz	skip	; must be taken
	ori	31	; error marker (only runs if bz was not taken)
skip	sub	k2,k2	; k2 = 0
	ori	18
	shiftl	k1,2	; k1 = 0x48
	vstore	v0,(k1)	; mem[0x48..0x4B] = 30 00 00 80
	vload	v3,(k1)	; v3 = 30 00 00 80
	load	k0,(k1)	; k0 = 30
	stop

	org	$40
	db	$10
	db	$FF
	db	$80
	db	$7F
	db	$20
	db	$01
	db	$80
	db	$01
