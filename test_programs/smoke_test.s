; smoke test for the multicycle processor (scalar + vector)
;
; Final scalar result should be:
; k0: 14   k1: 00    k2: FB    k3: 14
; and memory[30] = 14
;
; Final vector result should be:
; v0 = 11223300, v1 = 10203001
; memory[72..75] = 11 22 33 00
;
	ori	5	; k1 = 5
	add	k0,k1	; k0 = 5
	add	k0,k1	; k0 = 10 (0x0A)
	shiftl	k0,1	; k0 = 20 (0x14)
	sub	k2,k1	; k2 = 0 - 5 = 0xFB
	sub	k1,k1	; k1 = 0
	ori	30	; k1 = 30
	store	k0,(k1)	; mem[30] = 0x14
	load	k3,(k1)	; k3 = mem[30] = 0x14

	sub	k1,k1	; k1 = 0
	ori	16	; k1 = 16
	shiftl	k1,2	; k1 = 64 (address of vector A)
	vload	v0,(k1)	; v0 = mem[64..67] = 01 02 03 FF  (0x1A)

	sub	k1,k1	; k1 = 0
	ori	17	; k1 = 17
	shiftl	k1,2	; k1 = 68 (address of vector B)
	vload	v1,(k1)	; v1 = mem[68..71] = 10 20 30 01  (0x5A)

	vadd	v0,v1	; v0 = 11 22 33 00  (0x1E)

	sub	k1,k1	; k1 = 0
	ori	18	; k1 = 18
	shiftl	k1,2	; k1 = 72 (address of result)
	vstore	v0,(k1)	; mem[72..75] = 11 22 33 00  (0x1C)

	sub	k1,k1	; k1 = 0, so Z = 1
done	bz	done	;

	org	$40
	db	$01	; vector A, element 0 (mem[64])
	db	$02
	db	$03
	db	$FF
	db	$10	; vector B, element 0 (mem[68])
	db	$20
	db	$30
	db	$01
