; =====================================================================
; vtest5_loop: a loop mixing vector and scalar instructions
; =====================================================================
;
; WHY THIS TEST EXISTS
;   The other tests run each instruction once.
;   This test adds up 4 vectors with a loop, which checks that:
;     - vector instructions work correctly many times in a row,
;     - VADD can use a register that VLOAD wrote in the instruction
;       right before it (V1),
;     - a nop between vector instructions does nothing harmful,
;     - scalar instructions (add, sub) and a branch (bnz) still work
;       correctly when they are mixed with vector instructions,
;     - VLOAD never changes the K register that holds the address,
;       even after many uses (the pointer K2 must only change when
;       "add k2,k3" changes it).
;
; THE DATA (4 vectors, one after another, 16 bytes total)
;   0x40: 01 02 03 04
;   0x44: 05 06 07 08
;   0x48: 10 20 30 40
;   0x4C: 0A 0B 0C 0D
;   0x50: 00 00 00 00 (nothing is placed here, so it stays zero)
;
; SETUP (before the loop)
;   1. K1 = 0x40, then K2 = 0x40 (K2 is the pointer).
;   2. ori 16           K1 = 0x40 OR 0x10 = 0x50.
;   3. vload v0,(k1)    V0 = 00000000. V0 holds the running sum, so it
;                       is cleared first. (Reset already clears it, but
;                       this way the loop doesn't depend on reset.)
;   4. K1 = 01          (the amount to subtract from the counter)
;   5. K3 = 01, then shifted left by 2 = 04   (the stride: one vector
;                       is 4 bytes)
;   6. K0 = 04          (the loop counter: 4 vectors to add)
;
; THE LOOP (6 instructions, loops 4 times)
;   loop: vload v1,(k2)   V1 = the vector at the pointer
;         vadd v0,v1      V0 = V0 + V1 (byte by byte)
;         nop             does nothing
;         add k2,k3       pointer moves to the next vector
;         sub k0,k1       counter goes down by 1. This sets Z = 1 when
;                         the counter reaches 0.
;         bnz loop        go back while the counter is not 0. The jump
;                         is 6 instructions back, which fits in the
;                         4-bit branch offset (-8 to +7).
;
; REGISTERS AFTER EACH ITERATION
;   pass  V1 (just loaded)  V0 (running sum)  K2 after  K0 after
;    1      01020304          01020304          0x44       3
;    2      05060708          06080A0C          0x48       2
;    3      10203040          16283A4C          0x4C       1
;    4      0A0B0C0D          20334659          0x50       0 -> exit
;   Example for pass 4, byte by byte:
;     16+0A = 20, 28+0B = 33, 3A+0C = 46, 4C+0D = 59.
;
; AFTER THE LOOP
;   1. vstore v0,(k2)   K2 = 0x50, so mem[0x50..0x53] = 20 33 46 59.
;   2. vload v2,(k2)    V2 = 20334659 (read back what was stored).
;   3. load k3,(k2)     K3 = mem[0x50] = 20.
;   4. stop
;
; FAILURE MEANS:
;   timeout             : the loop never ended. Usually bnz or the Z
;                         flag is wrong, or K0/K1 got the wrong value.
;   k2 not 50           : the loop ran the wrong number of times, or
;                         VLOAD changed K2.
;   v0 wrong, v1 right  : VADD is wrong in a loop, or the sum was not
;                         cleared at the start.
;   v1 wrong            : the last VLOAD read the wrong address.
;   v2 or k3 wrong, v0 right: VSTORE or the read-back is broken.
;
; EXPECTED FINAL STATE (checked by tb/vector_tb.v using vtest5_loop.exp)
;   k0: 00   k1: 01   k2: 50   k3: 20
;   v0: 20334659   v1: 0A0B0C0D   v2: 20334659   v3: 00000000
;   mem[0x50..0x53] = 20 33 46 59
; =====================================================================

	sub	k1,k1
	ori	16
	shiftl	k1,2	; k1 = 0x40
	sub	k2,k2
	add	k2,k1	; k2 = 0x40 (pointer)
	ori	16	; k1 = 0x50 (memory here is all zeros)
	vload	v0,(k1)	; v0 = 00 00 00 00 (clear the sum)
	sub	k1,k1
	ori	1	; k1 = 1
	sub	k3,k3
	add	k3,k1
	shiftl	k3,2	; k3 = 4 (stride)
	sub	k0,k0
	add	k0,k3	; k0 = 4 (loop counter)
loop	vload	v1,(k2)	; v1 = next vector
	vadd	v0,v1	; v0 += v1
	nop
	add	k2,k3	; pointer += 4
	sub	k0,k1	; counter -= 1
	bnz	loop
	vstore	v0,(k2)	; k2 = 0x50: mem[0x50..0x53] = 20 33 46 59
	vload	v2,(k2)	; v2 = 20 33 46 59
	load	k3,(k2)	; k3 = 20
	stop

	org	$40
	db	$01
	db	$02
	db	$03
	db	$04
	db	$05
	db	$06
	db	$07
	db	$08
	db	$10
	db	$20
	db	$30
	db	$40
	db	$0A
	db	$0B
	db	$0C
	db	$0D
