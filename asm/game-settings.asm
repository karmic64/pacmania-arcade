
	.section ram_stack
settings	.block
region	.byte ?
lives	.byte ?
extend	.byte ?
rank	.byte ?
length	.byte ?
select	.byte ?
continue	.byte ?
	.bend
	.endsection


	.section ram_nvram
nvram_settings	.fill size(settings)
	.endsection
	
	.section prg_6
default_settings	.byte 0,2,1,1,0,0,0
	.endsection





USA_TOTAL_ROUNDS = 19
JP_TOTAL_ROUNDS = 23

ALL_TOTAL_ROUNDS = USA_TOTAL_ROUNDS + JP_TOTAL_ROUNDS

	.section prg_f
get_region_round_index
	ldx settings.region
	lda region_round_index_base_tbl,x
	clc
	adc $e1
	tax
	rts

region_round_index_base_tbl	.byte 0,19

	.endsection

	
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; patches
	
	* = prg_addr(FIXED_BANK-1,$df2a)
	.logical $df2a
	jsr set_initial_lives
	
	lda #2
	ldx settings.continue
	bne +
	sta $df
+	
	ldx settings.select
	dex
	stx $e2
	
	lda #$ff
	sta $e3
	
	jmp init_player_2
	
	
	
	.cerror * > $df44, "too long"
	.here
	
	
	
	* = prg_addr(FIXED_BANK,$e578)
	jsr set_initial_lives
	nop
	
	
	
	* = prg_addr(FIXED_BANK,$e4a9)
	.logical $e4a9
	jsr check_extra_life
	bcc $e4bc
	nop
	.here
	
	* = prg_addr(FIXED_BANK,$e4d6)
	.logical $e4d6
	jsr check_extra_life
	bcc $e4ec
	nop
	.here
	
	
	
	* = prg_addr(FIXED_BANK,$e32e)
	jmp check_ending
	* = prg_addr(FIXED_BANK,$e353)
	jmp check_endless_loop
	
	
	
	.section prg_f
	
init_player_2
	lda $de
	sta $0697+($de-$d5)
	lda $df
	sta $0697+($df-$d5)
	lda $e2
	sta $0697+($e2-$d5)
	lda $e3
	sta $0697+($e3-$d5)
	rts
	
	
	
set_initial_lives
	ldx settings.lives
	inx
	stx $de
	rts
	
	
check_extra_life
	ldx settings.extend
	lda _hi,x
	pha
	lda _lo,x
	pha
	rts
	
_tbl = [_50000,_100000,_150000,_nothing]
_lo	.byte <(_tbl-1)
_hi	.byte >(_tbl-1)
	
_100000
	lda $ef
	bne _award
_nothing
	clc
	rts
	
_award
	sec
	rts
	
_150000
	lda $ef
	beq _nothing
_50000
	lda $f0
	cmp #$05
	rts
	
	
	
check_ending
	lda settings.length
	cmp #2
	bcs _no_ending
	asl
	ora settings.region
	tax

	lda $e1
	cmp _last_round_tbl,x
	bcs _ending
	
_no_ending
	jmp $e335
	
_ending
	jmp $e5a8

_last_round_tbl
	.byte 18,22
	.byte 6,10
	
	
	
check_endless_loop
	lda settings.length
	cmp #2
	bne _no_loop
	ldx settings.region

	lda $e1
	cmp _loop_from_tbl,x
	bcc _no_loop
	
	lda _loop_to_tbl,x
	sta $e1
	
	lda #$04	;play "show must go on" cutscene
	jsr $8fa6
	
_no_loop
	jmp $e615

_loop_from_tbl
	.byte 19,23
_loop_to_tbl
	.byte 13,17
	
	


	.endsection
	
	
	
	
	
