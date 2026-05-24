
	.virtual $bb
ghost_mode_timer_tbl_base	.byte ?
ghost_mode_timer_tbl_index	.byte ?
ghost_mode_timer	.word ?

	.cerror * > $c2, "too long"
	.endv


	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; init

	* = prg_addr(4, $8b9e)
	.logical $8b9e
init_ghosts

	lda #0
	sta $b7	;red ghost normal

	ldx $03	;ghosts can jump?
	cpx #2
	ldy #0
	bcc +
	dey
+	sty $b6

	lda $c0ed,x	;set up home base location
	sta $b1
	lda $c0e9,x
	sta $b2
	lda $c0f5,x
	sta $b3
	lda $c0f1,x
	sta $b4

	jsr get_region_round_index

	lsr	;flip on mode change?
	lsr
	lsr
	tay
	lda _flip_on_mode_change_tbl,y
	pha
	txa
	and #7
	tay
	pla
	and $c00f,y	;bitmask table
	beq +
	lda #$ff
+	sta $b5

	ldy _ghost_mode_timer_index_tbl,x ;initialize ghost mode switcher
	sty ghost_mode_timer_tbl_base
	lda #0
	sta ghost_mode_timer_tbl_index
	lda ghost_mode_timer_tbl_lo,y
	sta ghost_mode_timer+0
	lda ghost_mode_timer_tbl_hi,y
	sta ghost_mode_timer+1

	;;; ghost spawns

	ldx round_rank_index
	lda _ghost_amount_tbl,x
	sta $af

	ldy #0
	ldx #0
_ghost_init_loop
	sty $b0

	lda _ghost_type_tbl,y
	sta $0746,x

	lda #0
	sta $0749,x
	lda #1
	sta $0747,x

	lda $03
	cmp #3
	bne +
	tya
	adc #9-1
	tay
+	lda _ghost_offs_index_tbl,y
	tay
	clc
	adc $b1
	sta $0740,x
	lda $b2
	adc #0
	sta $0741,x
	lda $b3
	clc
	adc _ghost_y_offs_tbl,y
	sta $0742,x
	lda $b4
	sta $0743,x
	lda _ghost_y_sub_tbl,y
	sta $0745,x

	ldy $b0
	iny
	txa
	clc
	adc #$10
	tax
	cpx $af
	bcc _ghost_init_loop


	; in jungly steps, the blue and yellow ghosts should stay in the pen for a bit

	lda $03
	cmp #$03
	bne +
	lda #7
	sta $0767
	sta $0777
	lda #2
	sta $0769
	lda #3
	sta $0779
	lda #4
	sta $d0
+

	rts


_flip_on_mode_change_tbl	.for i=0,i<(ALL_TOTAL_ROUNDS+7)/8,i=i+1
	b := 0
	.for j=0,j<8,j=j+1
		x := (i*8) + j
		v := x >= USA_TOTAL_ROUNDS ? PN1_P7[$a95c + (x-USA_TOTAL_ROUNDS)] : PN2_P7[$aa75 + x]
		.if !v
			b |= (1 << j)
		.endif
	.next
	.byte b
	.next


_ghost_amount_tbl		.for round = 0, round < ALL_TOTAL_ROUNDS, round=round+1
		.for rank = 0, rank < 4, rank=rank+1
			.if round < USA_TOTAL_ROUNDS
				.byte (PN2_P7[$ab78 + (rank * 20) + round + 1] - 6) * $10
			.else
				.byte (PN1_P7[$aa93 + (rank * 24) + (round-USA_TOTAL_ROUNDS) + 1] - 6) * $10
			.endif
		.next
	.next


_ghost_type_tbl
	.byte $06	;$01 - red
	.byte $01	;$03 - pink
	.byte $02	;$04 - blue
	.byte $00	;$05 - orange
	.byte $03	;$06 - purple
	.byte $04	;$07 - green
	.byte $04	;$07 - green
	.byte $05	;$08 - gray
	.byte $05	;$08 - gray

_ghost_offs_index_tbl	;higher value = farther up
	.byte $06,$04,$02,$00,$00,$05,$04,$03,$02
	.byte $07,$04,$00,$00,$00,$05,$04,$03,$02

_ghost_y_offs_tbl	.byte $00,$fd,$fa,$f7,$f4,$f1,$ee,$eb
_ghost_y_sub_tbl	.byte $00,$15,$12,$0f,$0c,$09,$06,$03


_ghost_mode_timer_index_tbl
_us_ghost_mode_timer_index_tbl	.for i=0,i<USA_TOTAL_ROUNDS,i=i+1
		.byte (PN2_P7[$aa1f + (i*2)] + $00) / 2
	.next
_jp_ghost_mode_timer_index_tbl	.for i=0,i<JP_TOTAL_ROUNDS,i=i+1
		.byte (PN1_P7[$a8fe + (i*2)] + $30) / 2
	.next

ghost_mode_timer_tbl_lo
us_ghost_mode_timer_tbl_lo	.text PN2_P7[$aa45:$aa74:2]
jp_ghost_mode_timer_tbl_lo	.text PN1_P7[$a92c:$a95b:2]
ghost_mode_timer_tbl_hi
us_ghost_mode_timer_tbl_hi	.text PN2_P7[$aa44:$aa74:2]
jp_ghost_mode_timer_tbl_hi	.text PN1_P7[$a92b:$a95b:2]




	.cerror * > $8e68, "too long"

	.here





	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; flee/chase swapping

	* = prg_addr(FIXED_BANK-1, $cff6)
	.logical $cff6

handle_ghost_mode_timer
	lda #0
	sta $b9
	sta $b8
	lda $8d
	bne _skip

	lda ghost_mode_timer
	ora ghost_mode_timer+1
	bne _dec

	ldx ghost_mode_timer_tbl_index
	txa
	sec
	adc ghost_mode_timer_tbl_base
	tay
	lda ghost_mode_timer_tbl_lo,y
	sta ghost_mode_timer
	lda ghost_mode_timer_tbl_hi,y
	sta ghost_mode_timer+1
	jmp handle_ghost_mode_timer_2

_dec
	lda ghost_mode_timer
	bne +
	dec ghost_mode_timer+1
+	dec ghost_mode_timer

_skip
	rts


	.cerror * > $d025, "too long"

	.here


	.section prg_5

handle_ghost_mode_timer_2

	inx
	cpx #3
	beq _speed_inc
	cpx #7
	beq _speed_inc
	cpx #5
	bne _no_effect

_red_ghost
	lda #$ff
	sta $b7
	gmi _speed_2_inc

_speed_inc
	lda ghost_speed_chase
	clc
	adc #4
	sta ghost_speed_chase

_speed_2_inc
	lda ghost_speed_flee
	clc
	adc #4
	sta ghost_speed_flee

_no_effect

	cpx #8
	bcs +
	stx ghost_mode_timer_tbl_index
	lda #$ff	;trigger ghost mode switch
	sta $b9
+
	rts


	.endsection










	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; targetting

	; rejig the chase target pointers
	* = prg_addr(FIXED_BANK-1, $d067)
	.byte $f2	;yellow	(changed)
	.byte $7f	;pink
	.byte $b0	;blue	(changed)
	.byte $6e	;purple
	.byte $6e	;green
	.byte $17	;black	(changed, should chase red)
	.byte $6e	;red	(changed, should chase pacman)

	* = prg_addr(FIXED_BANK-1, $d065)
	.byte $d1






	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; movement

	.section prg_5

	; this table is used to transform pixel x-coords to "world" x-coords
	; world_x = pixel_x - this_table[pixel_y]
world_x_sub_tbl	.for i=0,i<$0200,i=i+1
		.byte ($1ff-i)/3
	.next

get_world_x_sub	;y-pixel-pos in AY, A should be loaded last
	bne +
	lda world_x_sub_tbl,y
	rts

+	lda world_x_sub_tbl+$100,y
	rts

	.endsection


	
	* = prg_addr(FIXED_BANK-1, $d36f)
	.logical $d36f
handle_ghost_movement
	;; convert ghost x-coord to world coords

	ldy $94
	lda $95
	jsr get_world_x_sub
	sta $14
	lda $92
	sec
	sbc $14
	sta $92
	lda $93
	sbc #0
	and #1
	sta $93

	ldy $0742,x
	lda $0743,x
	jsr get_world_x_sub
	sta $14
	lda $0740,x
	sec
	sbc $14
	sta $14
	lda $0741,x
	sbc #0
	and #1
	sta $15

	;; main movement check
	
	lda frame_count_high
	and #1
	asl
	asl
	asl
	ora #7
	tay
	
_loop
	sty $c7
	
	lda _direction_check_tbl,y
	php
	
	lda $0749,x
	jsr convert_direction
	clc
	adc _direction_add_tbl,y
	and #3
	tay
	
	plp
	beq _check_ok
	jsr check_ghost_target_direction
	bcs _next
	
_check_ok
	lda _direction_mask_tbl,y
	and $074f,x
	bne _go
	
_next
	ldy $c7
	dey
	bpl _loop
	rts
	
_go
	lda _direction_handler_tbl_hi,y
	pha
	lda _direction_handler_tbl_lo,y
	pha
	rts
	
	
_up	=	$d423
_down	=	$d465
_left	=	$d4a2
_right	=	$d4cb


_DIRECTION_HANDLERS = [_up,_left,_down,_right]
_direction_handler_tbl_lo	.byte <(_DIRECTION_HANDLERS - 1)
_direction_handler_tbl_hi	.byte >(_DIRECTION_HANDLERS	- 1)
	
	;up/left/down/right -> up/down/left/right
_direction_mask_tbl	.byte 1,4,2,8

_direction_add_tbl	.text PN2_P7[$b7ea:$b7fa]
_direction_check_tbl	.text PN2_P7[$b7fa:$b80a]
	
	
	
	.cerror * > $d423, "too long"
	.here
	

	
	.section prg_f
	
convert_direction
	beq +
	eor #3
	bne +
	eor #3
+	rts



check_ghost_target_direction
	lda _hi,y
	pha
	lda _lo,y
	pha
	rts
	
_handlers = [_up,_left,_down,_right]
_lo	.byte <(_handlers-1)
_hi	.byte >(_handlers-1)

_up
	lda $94
	cmp $0742,x
	lda $95
	sbc $0743,x
	rts

_down
	lda $0742,x
	cmp $94
	lda $0743,x
	sbc $95
	rts
	
_left
	lda $92
	cmp $14
	lda $93
	sbc $15
	rts
	
_right
	lda $14
	cmp $92
	lda $15
	sbc $93
	rts
	
	
	
	.endsection




	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; jumping

	;.comment	; not used because then the green ghosts jump so low you can't get hit
	* = prg_addr(FIXED_BANK-1, $d31f)
	.logical $d31f
set_ghost_jump
	ldy $ec
	lda $0746,x
	cmp #5
	beq _black
	cmp #4
	bne $d33d

_green
	tya
	lsr
	gpl _sub

_black
	tya
	lsr
	lsr
_sub
	lsr
	sta $14
	tya
	sec
	sbc $14
	;jmp $d33a
	.fill $d33a-*,$ea

	.cerror * > $d33a, "too long"

	.here
	;.endc



	
	