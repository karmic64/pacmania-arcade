
	.section ram_stack
round_rank_index	.byte ?
	.endsection

	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; pacman
	
	* = prg_addr(4,$8b5a)
	.logical $8b5a
set_pacman_speed	;and world id....
	jsr get_region_round_index
	asl
	asl
	ora settings.rank
	sta round_rank_index
	tay
	lda pacman_speed_tbl,y
	sta $d4
	
	lda round_world_id_tbl,x
	sta $03
	
	jmp init_ghost_speeds
	
	.cerror * > $8b7a, "too long"
	.here

	.section prg_4
round_world_id_tbl
	.byte 0
	.byte 1,1
	.byte 2,2
	.byte 3,3
	.byte 0,0,0
	.byte 1,1,1
	.byte 2,2,2
	.byte 3,3,3

	.byte 0,0
	.byte 1,1,1
	.byte 2,2,2
	.byte 3,3,3
	.byte 0,0,0
	.byte 1,1,1
	.byte 2,2,2
	.byte 3,3,3

	.endsection
	
	.section prg_5
pacman_speed_tbl
	.for round = 0, round < ALL_TOTAL_ROUNDS, round=round+1
		.for rank = 0, rank < 4, rank=rank+1
			.if round < USA_TOTAL_ROUNDS
				.byte PN2_P7[$ac18 + (rank * 20) + round + 1] * 4
			.else
				.byte PN1_P7[$ab53 + (rank * 24) + (round-USA_TOTAL_ROUNDS) + 1] * 4
			.endif
		.next
	.next
	.endsection
	
	
	
	* = prg_addr(4,$8ae5)
	jmp $8ae8
	lda $d4
	
	* = prg_addr(FIXED_BANK-1,$db33)
	.logical $db33
	lda $db
	clc
	adc #4 * 4
	sta $db
	.fill $db3b-*,$ea
	.here
	
	* = prg_addr(FIXED_BANK,$e11d)
	lda $d4
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;; ghosts
	
	.section ram_stack
ghost_speeds
ghost_speed_chase	.byte ?
ghost_speed_flee	.byte ?
ghost_speed_blue	.byte ?
ghost_speed_eyes	.byte ?
	.endsection
	
	;00 yellow <- 05 orange
	;01 pink <- 03 pink
	;02 blue <- 04 blue
	;03 purple <- 06 purple
	;04 green <- 07 green
	;05 black <- 08 gray
	;06 angry red <- 02 angry red
	;(01 red from the arcade version is unaccounted for)
	;UPDATE we're now using red as the base not angry red
ARCADE_TO_NES_GHOST_MAP = [-1,6,6,1,2,0,3,4,5]
NES_TO_ARCADE_GHOST_MAP = [5,3,4,6,7,8,1]
	
	
	.section prg_4
init_ghost_speeds
	ldy round_rank_index
	lda ghost_speed_tbl,y
	sta ghost_speed_chase
	sec
	sbc #2 * 4
	sta ghost_speed_flee
	clc
	adc #10 * 4
	sta ghost_speed_eyes
	
	;original game uses round number / 4
	;round number / 4 * 4 = just the round number...
	lda ghost_speed_tbl,y
	sec
	adc $e1
	sec
	sbc #9 * 4
	sta ghost_speed_blue
	rts


ghost_speed_subtract_tbl
	.for ghost = 0, ghost < len(NES_TO_ARCADE_GHOST_MAP), ghost=ghost+1
		.byte PN2_P7[$b753 + NES_TO_ARCADE_GHOST_MAP[ghost]] * 4
	.next

ghost_state_speed_index_tbl
	.byte 0,1,2,2,2,3,0,0
	.endsection
	
	
	
	.section prg_5
	
ghost_speed_tbl
	.for round = 0, round < ALL_TOTAL_ROUNDS, round=round+1
		.for rank = 0, rank < 4, rank=rank+1
			.if round < USA_TOTAL_ROUNDS
				.byte PN2_P7[$abc8 + (rank * 20) + round + 1] * 4
			.else
				.byte PN1_P7[$aaf3 + (rank * 24) + (round-USA_TOTAL_ROUNDS) + 1] * 4
			.endif
		.next
	.next

	.endsection
	
	
	
	* = prg_addr(FIXED_BANK-1,$cfaf)
	.logical $cfaf
get_ghost_speed
	ldy $0747,x
	lda ghost_state_speed_index_tbl,y
	tay
	lda ghost_speeds,y
	ldy $0746,x
	cpy #6	;is red ghost?
	bne _normal
	bit $b7
	;bmi _angry_red
	bmi $cfd5
_normal
	sec
	sbc ghost_speed_subtract_tbl,y
	jmp $cfd5

_angry_red
	;sec
	;sbc #PN2_P7[$b753 + 2]	;this is 0!
	;jmp $cfd5
	
	.fill $cfd5-*,$ea
	.here
	
	
	
	