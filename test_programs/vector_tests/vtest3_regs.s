; =====================================================================
; vtest3_regs: all four vector registers, and the register-number
;              wiring of VADD
; =====================================================================
;
; WHY THIS TEST EXISTS
;   The other tests mostly use V0 and V1. A wiring mistake in the
;   register numbers (for example, using IR[5:4] where IR[7:6] is
;   needed) might not show up with only those two. In this design:
;     - vreg1 (first source, also X1 and VSTORE's data) = IR[7:6]
;     - vreg2 (second source, X2)                      = IR[5:4]
;     - vregw (destination)                            = IR[7:6]
;   This test loads all four registers, uses each one as a source and
;   as a destination, and checks three cases:
;     a) VADD with the SAME register as both sources (vadd v2,v2).
;     b) The second source of VADD must not change (vadd v3,v0 must
;        leave V0 unchanged).
;     c) VSTORE of a register other than V0 (vstore v1).
;   It also uses K2 and K0 as address registers instead of K1, which
;   checks the R2 field of VLOAD/VSTORE/LOAD.
;
; THE DATA
;   0x40: 01 02 03 04
;   0x44: 10 20 30 40
;   0x48: 05 05 05 05
;   0x4C: FF FF FF FF
;
; STEPS
;   1. K2 = 0x40 (pointer), then K1 = 04 (stride, the size of one
;      vector in bytes).
;   2. vload v0,(k2)   V0 = 01020304.   Then K2 = 0x44.
;   3. vload v1,(k2)   V1 = 10203040.   Then K2 = 0x48.
;   4. vload v2,(k2)   V2 = 05050505.   Then K2 = 0x4C.
;   5. vload v3,(k2)   V3 = FFFFFFFF.
;   6. vadd v2,v2      Both sources are V2:
;                        05+05 = 0A in every byte, so V2 = 0A0A0A0A.
;   7. vadd v3,v0      FF+01 = 00, FF+02 = 01, FF+03 = 02, FF+04 = 03
;                      (each byte wraps), so V3 = 00010203.
;                      V0 must stay 01020304.
;   8. vadd v1,v3      10+00 = 10, 20+01 = 21, 30+02 = 32, 40+03 = 43
;                      so V1 = 10213243.
;   9. vadd v0,v1      01+10 = 11, 02+21 = 23, 03+32 = 35, 04+43 = 47
;                      so V0 = 11233547. This uses V0 again, so if
;                      step 7 had changed V0, this result is wrong.
;  10. add k2,k1       K2 = 0x50.
;  11. vstore v1,(k2)  mem[0x50..0x53] = 10 21 32 43.
;  12. K0 = 0x50, then K1 = 03, then K0 = 0x53.
;  13. load k3,(k0)    K3 = mem[0x53] = 43 (last byte VSTORE wrote).
;  14. stop
;   Each VADD uses the result of the one before it, so one wrong
;   step makes the later results wrong too.
;
; FAILURE MEANS:
;   v2 wrong (others right): VADD with the same register twice fails.
;   v3 wrong               : VADD v3,v0 failed, possibly because a
;                            byte did not wrap (FF+01 = 00).
;   v0 wrong, v1 and v3 right: V0 was changed in step 7, when it was
;                            only the second source.
;   result ended up in the wrong register: the destination number is
;                            wired from the wrong IR bits.
;   k3 wrong, v1 right     : VSTORE of V1 failed (X1 was loaded from
;                            the wrong register, or the bytes were
;                            written in the wrong order).
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest3_regs.exp)
;   k0: 53   k1: 03   k2: 50   k3: 43
;   v0: 11233547   v1: 10213243   v2: 0A0A0A0A   v3: 00010203
;   mem[0x50..0x53] = 10 21 32 43
; =====================================================================

	sub	k2,k2
	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	add	k2,k1	; k2 = 0x40 (pointer)
	sub	k1,k1
	ori	4	; k1 = 4 (stride)
	vload	v0,(k2)	; v0 = 01 02 03 04
	add	k2,k1	; k2 = 0x44
	vload	v1,(k2)	; v1 = 10 20 30 40
	add	k2,k1	; k2 = 0x48
	vload	v2,(k2)	; v2 = 05 05 05 05
	add	k2,k1	; k2 = 0x4C
	vload	v3,(k2)	; v3 = FF FF FF FF
	vadd	v2,v2	; v2 = 0A 0A 0A 0A (same register twice)
	vadd	v3,v0	; v3 = 00 01 02 03 (v0 must stay 01 02 03 04)
	vadd	v1,v3	; v1 = 10 21 32 43
	vadd	v0,v1	; v0 = 11 23 35 47
	add	k2,k1	; k2 = 0x50
	vstore	v1,(k2)	; mem[0x50..0x53] = 10 21 32 43
	sub	k0,k0
	add	k0,k2	; k0 = 0x50
	sub	k1,k1
	ori	3
	add	k1,k0	; k1 = 0x53
	load k3,(k1)	; k3 = mem[0x53] = 43
	sub k1,k1	; k1 = 0
	ori 2	; k1 = 2
	add k1,k0	; k1 = 0x52
	load k3,(k1)	; k3 = mem[0x52]
	sub k1,k1
	ori 1
	add k1,k0
	load k3,(k1)	; k3 = mem[0x51]
	load k3,(k0)	; k3 = mem[0x50]


	stop

	org	$40
	db	$01
	db	$02
	db	$03
	db	$04
	db	$10
	db	$20
	db	$30
	db	$40
	db	$05
	db	$05
	db	$05
	db	$05
	db	$FF
	db	$FF
	db	$FF
	db	$FF
