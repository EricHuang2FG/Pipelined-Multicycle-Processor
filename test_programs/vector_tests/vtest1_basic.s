; =====================================================================
; vtest1_basic: the example from the project handout
; =====================================================================
;
; WHY THIS TEST EXISTS
;   This is the simplest complete use of all three new instructions:
;   VLOAD two vectors, VADD them, VSTORE the result. This is the same
;   example as in the given zip, with the same numbers. 
;
; THE DATA (placed in memory by the org/db lines at the bottom)
;   mem[0x40..0x43] = 05 06 07 08   (vector A)
;   mem[0x44..0x47] = 01 02 03 04   (vector B)
;   The data starts at 0x40 so it does not overlap the program, which
;   starts at 0x00 and is less than 0x20 bytes long.
;
; HOW VECTOR VALUES ARE WRITTEN IN THIS FILE
;   A vector register holds 4 bytes. Element 0 is the byte from the
;   lowest address, and it is stored in the top 8 bits [31:24].
;   So loading 05 06 07 08 from memory gives V0 = 05060708.
;
; STEPS
;   1. sub k1,k1 / ori 16 / shiftl k1,2
;        K1 = 0, then 16 (0x10), then 0x10 x 4 = 0x40.
;        ori can only OR in a 5-bit value (0 to 31), so a bigger
;        address is built by ORing a small value and shifting it.
;   2. vload v0,(k1)   V0 = mem[0x40..0x43] = 05060708.
;   3. sub k1,k1 / ori 17 / shiftl k1,2   K1 = 17 x 4 = 0x44.
;   4. vload v1,(k1)   V1 = mem[0x44..0x47] = 01020304.
;   5. vadd v0,v1      Each pair of bytes is added separately:
;                        05+01 = 06, 06+02 = 08, 07+03 = 0A, 08+04 = 0C
;                      so V0 = 06080A0C. V1 must stay 01020304.
;   6. K1 = 0x40 again (same three instructions as step 1).
;   7. vstore v0,(k1)  mem[0x40..0x43] = 06 08 0A 0C.
;                      This overwrites vector A in memory.
;   8. vload v2,(k1)   Reads the 4 bytes just stored into V2.
;                      V2 must equal V0 = 06080A0C.
;   9. load k0,(k1)    K0 = mem[0x40] = 06 (element 0 of the result).
;                      This load uses K1 as its address. VLOAD and
;                      VSTORE increase R2 (a temporary copy of K1)
;                      to reach the next byte, but they must never
;                      change K1 itself. If they did, this load would
;                      read from the wrong address.
;  10. sub k2,k2 / add k2,k1   K2 = 0x40.
;      sub k1,k1 / ori 3 / add k2,k1   K1 = 03, K2 = 0x43.
;  11. load k3,(k2)    K3 = mem[0x43] = 0C (element 3, the LAST byte
;                      VSTORE writes). This checks that VSTORE ran
;                      for all 4 bytes, not just the first ones.
;  12. stop
;
; FAILURE MEANS:
;   v1 wrong              : VLOAD is broken (v1 is only ever loaded).
;   v1 right, v0 wrong    : VADD is broken (or it wrote the wrong
;                           register).
;   v0 right, v2 wrong    : VSTORE wrote the wrong bytes or addresses.
;   k0 wrong              : VSTORE element 0 is wrong, or VLOAD/VSTORE
;                           changed K1.
;   k3 wrong              : VSTORE did not write all 4 bytes, or wrote
;                           them in the wrong order.
;   v3 not 00000000       : something wrote V3 by mistake.
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest1_basic.exp)
;   k0: 06   k1: 03   k2: 43   k3: 0C
;   v0: 06080A0C   v1: 01020304   v2: 06080A0C   v3: 00000000
;   mem[0x40..0x43] = 06 08 0A 0C
; =====================================================================

	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	vload	v0,(k1)	; v0 = 05 06 07 08
	sub	k1,k1
	ori	17
	shiftl	k1,2	; k1 = 0x44
	vload	v1,(k1)	; v1 = 01 02 03 04
	vadd	v0,v1	; v0 = 06 08 0A 0C
	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	vstore	v0,(k1)	; mem[0x40..0x43] = 06 08 0A 0C
	vload	v2,(k1)	; read the stored vector back: v2 = 06 08 0A 0C
	load	k0,(k1)	; k0 = mem[0x40] = 06 (also checks k1 was not changed by vload/vstore)
	sub	k2,k2
	add	k2,k1	; k2 = 0x40
	sub	k1,k1
	ori	3
	add	k2,k1	; k2 = 0x43
	load	k3,(k2)	; k3 = mem[0x43] = 0C (last element written by vstore)
	stop

	org	$40 ; next bytes starting at address 40
	db	$05 ; define byte means to put this exact value at that address
	db	$06
	db	$07
	db	$08
	db	$01
	db	$02
	db	$03
	db	$04
