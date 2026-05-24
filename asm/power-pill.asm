	
	
	
	
	.section prg_5
	
power_pill_time_tbl_lo	.for round = 0, round < ALL_TOTAL_ROUNDS, round=round+1
		.for rank = 0, rank < 4, rank=rank+1
			.if round < USA_TOTAL_ROUNDS
				.byte PN2_P7[$aad8 + (((rank * 20) + round + 1) * 2) + 1]
			.else
				.byte PN1_P7[$a9d3 + (((rank * 24) + (round-USA_TOTAL_ROUNDS) + 1) * 2) + 1]
			.endif
		.next
	.next
	
power_pill_time_tbl_hi	.for round = 0, round < ALL_TOTAL_ROUNDS, round=round+1
		.for rank = 0, rank < 4, rank=rank+1
			.if round < USA_TOTAL_ROUNDS
				.byte PN2_P7[$aad8 + (((rank * 20) + round + 1) * 2)]
			.else
				.byte PN1_P7[$a9d3 + (((rank * 24) + (round-USA_TOTAL_ROUNDS) + 1) * 2)]
			.endif
		.next
	.next
	
	.endsection
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;; clock
	
	
	* = prg_addr(FIXED_BANK, $e0fd)
	.logical $e0fd
blue_timer_clock
	lda $83
	bne +
	lda $d0
	beq +
	dec $d0
+	
	lda $d2
	beq _ret
	
	dec $d1
	bne _ret
	dec $d2
	bne _ret
	
	lda #0
	sta $8e
	sta mus_ss_tempo+2
	sta mus_tr_pattern_index+6
	lda $d4
	sta $db
	
_ret
	rts
	
	.cerror * > $e122, "too long"
	.here
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;; trigger
	
	* = prg_addr(FIXED_BANK, $e122)
	.logical $e122
	lsr
	ldx round_rank_index
	lda power_pill_time_tbl_lo,x
	sta $d1
	lda power_pill_time_tbl_hi,x
	sta $d2
	bcc +
	lsr $d2
	ror $d1
+	
	lda $d1
	beq +
	inc $d2
+	
	lda #1
	sta $83
	inc mus_fright_init_flag
	rts
	
	
	
ghost_flash_hook
	beq +
	lda #$03
	sta $0747,x
+	jmp $d12c
	
	
	.cerror * > $e196, "too long"
	.here
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;; flash
	
	* = prg_addr(FIXED_BANK-1, $d1d6)
	.logical $d1d6
	ldy $d2
	dey
	bne $d1eb
	lda $d1
	bmi $d1eb
	jmp ghost_flash_hook
	
	
	.cerror * > $d1e2,"too long"
	.here



	;;;;;; determine if ghost should be fleeing/chasing depending on mode timer

	.section prg_f
set_ghost_mode
	;lda #1
	and ghost_mode_timer_tbl_index
	eor #1
	sta $0747,x
	rts
	.endsection

	* = prg_addr(FIXED_BANK-1, $d1e8)
	jsr set_ghost_mode
	* = prg_addr(FIXED_BANK-1, $d1f4)
	jsr set_ghost_mode
	
	
	
	
	
	