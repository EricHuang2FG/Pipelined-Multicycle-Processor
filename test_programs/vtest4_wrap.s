; =====================================================================
; vtest4_wrap: VLOAD and VSTORE addresses wrap from 0xFF to 0x00
; =====================================================================
;
; WHY THIS TEST EXISTS
;   The handout defines VLOAD as reading MEM[R2], MEM[(R2+1) MOD 256],
;   MEM[(R2+2) MOD 256] and MEM[(R2+3) MOD 256]. "MOD 256" means the
;   addressa after 0xFF is 0x00. In this design R2 is
;   8 bits, so R2 + 1 should wrap from FF to 00. This test
;   checks that it does, for both VLOAD and VSTORE.
;
; HOW IT WORKS
;   A vector at address 0xFE uses bytes 0xFE, 0xFF, 0x00 and 0x01.
;   Bytes 0x00 and 0x01 are the program's own first two instructions:
;     address 0x00: sub k1,k1 = 01 01 0110       = 0x56
;     address 0x01: ori 31    = 11111 111        = 0xFF
;   So the expected vector includes those two instruction bytes.
;   Later, VSTORE overwrites addresses 0x00 and 0x01. That's safe
;   because the processor has already run those two instructions and
;   never goes back to them (the PC only moves forward here).
;
; THE DATA
;   mem[0xFE] = AA, mem[0xFF] = BB  (the org $FE lines at the bottom)
;   mem[0x40..0x43] = 01 01 01 01
;
; STEPS
;   1. sub k1,k1 / ori 31   K1 = 1F.
;   2. shiftl k1,3          K1 = 1F x 8 = F8.
;   3. ori 6                K1 = F8 OR 06 = FE.
;   4. vload v0,(k1)        Reads FE, FF, then wraps to 00, 01:
;                           V0 = AA BB 56 FF = AABB56FF.
;   5. sub k3,k3 / add k3,k1   K3 = FE (keep the address for later).
;   6. K1 = 0x40, then vload v1,(k1)   V1 = 01010101.
;   7. vadd v0,v1           AA+01 = AB, BB+01 = BC, 56+01 = 57,
;                           FF+01 = 00 (byte wrap), so V0 = ABBC5700.
;   8. vstore v0,(k3)       Writes FE = AB, FF = BC, then wraps:
;                           00 = 57, 01 = 00.
;   9. vload v2,(k3)        Reads the same 4 bytes back (wrapping again):
;                           V2 = ABBC5700.
;  10. load k0,(k3)         K0 = mem[0xFE] = AB. This also checks that
;                           K3 is still FE after VLOAD/VSTORE used it.
;  11. sub k2,k2 / load k2,(k2)   K2 = mem[0x00] = 57. This directly
;                           checks that VSTORE wrapped and wrote 0x00.
;  12. stop
;
; FAILURE MEANS:
;   v0 and v2 wrong in their last two bytes: VLOAD did not wrap, so
;                         it read other bytes instead of 0x00 and 0x01.
;   v0 right, k2 not 57 : VSTORE did not wrap, so address 0x00 was
;                         not written.
;   v0 right, v2 wrong  : VSTORE or the second VLOAD wrapped wrongly.
;   k0 wrong            : VSTORE's first byte is wrong, or K3 was
;                         changed by VLOAD/VSTORE.
;   timeout             : VSTORE wrote to the wrong place and
;                         overwrote instructions that had not run yet.
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest4_wrap.exp)
;   k0: AB   k1: 40   k2: 57   k3: FE
;   v0: ABBC5700   v1: 01010101   v2: ABBC5700   v3: 00000000
;   mem[0xFE] = AB, mem[0xFF] = BC, mem[0x00] = 57, mem[0x01] = 00
; =====================================================================

	sub	k1,k1	; (byte 0x00 = 56)
	ori	31	; (byte 0x01 = FF) k1 = 1F
	shiftl	k1,3	; k1 = F8
	ori	6	; k1 = FE
	vload	v0,(k1)	; v0 = AA BB 56 FF (wraps to 0x00 and 0x01)
	sub	k3,k3
	add	k3,k1	; k3 = FE (save the address)
	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	vload	v1,(k1)	; v1 = 01 01 01 01
	vadd	v0,v1	; v0 = AB BC 57 00
	vstore	v0,(k3)	; mem[FE,FF,00,01] = AB BC 57 00
	vload	v2,(k3)	; v2 = AB BC 57 00
	load	k0,(k3)	; k0 = mem[0xFE] = AB (k3 must still be FE)
	sub	k2,k2
	load	k2,(k2)	; k2 = mem[0x00] = 57
	stop

	org	$40
	db	$01
	db	$01
	db	$01
	db	$01

	org	$FE
	db	$AA
	db	$BB
