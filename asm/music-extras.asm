	
	.section ram_music_extras
mus_paused	.byte ?
mus_fright_init_flag	.byte ?

mus_ss_tempo_save	.fill MUS_AMT_SONG_SLOTS
mus_tr_pattern_index_save	.fill MUS_AMT_TRACKS
	.endsection
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; old musicroutine replacements
	
	* = prg_addr(0,$8002)
	jmp mus_ingame_play
	jmp mus_ingame_init
	jmp mus_reset
	
	
	
	.section prg_0
	
	
mus_ingame_init
	inc $05cf
	ldx #0
	jmp mus_init_song
	
	
mus_ingame_play
	lda mus_paused
	bne _is_paused
	
	
	lda mus_tr_pattern_index+0
	ora mus_tr_pattern_index+1
	ora mus_tr_pattern_index+2
	ora mus_tr_pattern_index+3
	ora mus_tr_pattern_index+4
	sta $05cf
	
	
	lda mus_fright_init_flag
	beq +
	dec mus_fright_init_flag
	ldy #14 + 2
	ldx #2
	jsr mus_init_song
+	
	
	
	lda $05e7
	bpl _no_sfx
	lda #0
	sta $05e7
	
	lda $05e8
	
	cmp #$0c	;duplicate jump effect
	bne +
	lda #6
+	
	
	ldx #3
	cmp #4	;ghost_eat
	beq +
	ldx #1
+	cmp #8	;courage bonus
	bne +
	dex
+	clc
	adc #14
	;cmp #MUS_AMT_SONGS
	;bcs _no_sfx
	tay
	jsr mus_init_song
	
_no_sfx
	
	
	lda mus_tr_pattern_index+5
	ora mus_tr_pattern_index+7
	bne +
	sta $fa
+	
	
	jmp mus_play
	
_is_paused
	rts
	
	
	
	
	.endsection
	
	
	
	.section prg_e_mute
	
	lda #0
	sta $f9
	sta $fa
	sta mus_paused
	sta mus_fright_init_flag
	jmp mus_reset
	
	.endsection
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
	
	
	.section prg_f
	
	
mus_play_bank
	lda #$00
	sta $8000
	jsr $8002
	lda current_prg_bank
	sta $8000
	rts
	

mus_pause
	inc mus_paused
	
	.for i=0, i<MUS_AMT_SONG_SLOTS, i=i+1
		lda mus_ss_tempo+i
		sta mus_ss_tempo_save+i
	.next
	
	.for i=0, i<MUS_AMT_TRACKS, i=i+1
		lda mus_tr_pattern_index+i
		sta mus_tr_pattern_index_save+i
	.next
	
	jmp mus_reset
	
	
mus_unpause
	jsr mus_reset
	
	.for i=0, i<MUS_AMT_SONG_SLOTS, i=i+1
		lda mus_ss_tempo_save+i
		sta mus_ss_tempo+i
	.next
	
	.for i=0, i<MUS_AMT_TRACKS, i=i+1
		lda mus_tr_pattern_index_save+i
		sta mus_tr_pattern_index+i
	.next
	
	dec mus_paused
	rts
	
	
	
	.endsection
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; misc ingame hacks
	
	
	.section prg_4

mute_8a53
	jsr $df77
	jmp $8a53
	
	.endsection
	
	
	
	
	* = prg_addr(FIXED_BANK-1,$deb8)
	jsr mus_pause
	* = prg_addr(FIXED_BANK-1,$dee2)
	jsr mus_unpause
	
	
	
	
	* = prg_addr(4,$97c0)
	nop	;don't play select sound when selecting a world
	nop
	nop
	
	
	
	
	* = prg_addr(4,$8a10)
	jsr mute_8a53
	
	
	
	
	
	* = prg_addr(FIXED_BANK-1,$df46)
	lda current_prg_bank
	* = prg_addr(FIXED_BANK-1,$df4f)
	jsr $8005
	pla
	jmp set_prg_bank._set
	
	
	
	
	* = prg_addr(FIXED_BANK-1,$dba4)
	lda #0	;always normal dot sound
	
	* = prg_addr(FIXED_BANK-1,$dbe0)
	lda #5	;power-pellet effect when collecting
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
