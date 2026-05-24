	.enc "8x8-font"



	#add_custom SOUND_TEST,sound_test.sound_test_main
	#add_nmi_handler SOUND_TEST,sound_test.sound_test_nmi_handler



	.section prg_6

sound_test	.block

	.virtual custom_zp_end
sound_test_cursor	.byte ?

sound_test_id
sound_test_music	.byte ?
sound_test_sfx	.byte ?
sound_test_pcm	.byte ?
	.endv

sound_test_main

	jsr mute_all

	;;; set chr banks

	jsr set_default_chr_banks

	;;; init nametables

	jsr clear_nametables

	ldy #0
_nt_init_loop
	lda sound_test_nt_data,y
	bmi _nt_init_done
	sta $2006
	iny
	lda sound_test_nt_data,y
	sta $2006
	iny
-	lda sound_test_nt_data,y
	iny
	cmp #$ff
	beq _nt_init_loop
	sta $2007
	gne -

_nt_init_done

	ldx #0
	stx sound_test_cursor
	stx sound_test_music
	stx sound_test_sfx
	stx sound_test_pcm

	;ldx #0
	jsr render_sound_id
	ldx #1
	jsr render_sound_id
	ldx #2
	jsr render_sound_id

	;;; init main

	lda #<options_menu.options_menu_palette
	ldx #>options_menu.options_menu_palette
	jsr init_custom_palette_fade_in

	lda #NMI_HANDLER_SOUND_TEST
	sta nmi_handler_id

	jmp nmi._exit



	;;;;;;;;;;;;;;;; nmi handler

sound_test_nmi_handler

	;;; rendering

	ldx sound_test_cursor
	jsr render_sound_id

	jsr nmi_handle_custom
	jsr clear_oam

	;;; palette fade

	jsr custom_palette_fade
	jsr exit_custom_on_fadeout_done

	;;; visualizer

	jsr visualizer

	;;; cursor control

	ldy custom_palette_fade_speed
	dey
	bpl _cursor_disabled

	lda $09	;select?
	and #$04
	beq _no_select
	jsr mute_all
	lda #CUSTOM_OPTIONS
	sta custom_exit_to
	lda #$0c
	sta custom_palette_fade_speed
	gne _cursor_disabled
_no_select

	;; up/down?

	lda $09
	and #$30
	beq _no_move_cursor

	ldx sound_test_cursor

	and #$10
	beq _cursor_down

_cursor_up
	dex
	bpl _set_cursor
	ldx #2
	gne _set_cursor

_cursor_down
	inx
	cpx #3
	bcc _set_cursor
	ldx #0

_set_cursor
	stx sound_test_cursor

_no_move_cursor

	;; left-right?

	lda $09
	and #$c0
	beq _no_change_id

	ldx sound_test_cursor
	ldy sound_test_id,x

	asl
	bcs _id_inc

_id_dec
	dey
	bpl _set_id
	ldy id_max_tbl,x
	gne _set_id

_id_inc
	tya
	iny
	cmp id_max_tbl,x
	bcc _set_id
	ldy #0

_set_id
	sty sound_test_id,x

_no_change_id

	;; A/B?

	lda $09
	and #3
	beq _no_tune_control

	jsr mute_all

	lda $09
	lsr
	bcc _no_tune_control

	jsr start_playing

_no_tune_control


_cursor_disabled

	;;; render cursor

	lda sound_test_cursor
	asl
	asl
	asl
	asl
	adc #$43
	ldy #$0c
	jsr setup_cursor_sprite




	lda #$1e
	sta $05

	jmp nmi._exit





	;;;;;;;;;;;;;;;;;; playback routines

mute_all
	lda #0
	sta $f002
	jmp mus_reset



start_playing
	ldx sound_test_cursor
	lda _hi,x
	pha
	lda _lo,x
	pha
	ldy sound_test_id,x
	rts

_HANDLERS = [_mus,_sfx,_pcm]
_hi	.byte >(_HANDLERS-1)
_lo	.byte <(_HANDLERS-1)

_mus
	lda mus_id_tbl,y
	sta custom_music_init_flag
	rts

_sfx
	lda sfx_id_tbl,y
	sta custom_music_init_flag
	rts

_pcm
	tya
	tax
	jmp init_sample





	;;;;;;;;;;;;;;;;;;;;; visualizer

visualizer

	inc $72

	.virtual custom_temp
_current_channel	.byte ?

_volume	.byte ?
_duty	.byte ?
_pitch	.word ?

_temp	.word ?

	.endv

	ldy #3
_main_loop
	sty _current_channel

	;;; determine if channel is active

	ldx mus_ch_track,y
	bmi _next_channel
	lda mus_tr_pattern_index,x
	beq _next_channel
	lda mus_tr_note,x
	bmi _next_channel

	;;; get volume (if 0 then the channel is inactive)

	lda mus_tr_pattern_volume,x
	asl
	asl
	asl
	asl
	ora mus_tr_volume,x
	tay
	jsr get_volume_from_table
	beq _next_channel
	sta _volume

	;;;

	lda mus_tr_duty,x
	and #3
	eor #1
	sta _duty

	;;; get effected pitch	(as a full 16-bit range, we use the upper byte as x-pos)

	jsr _get_pitch

	;;; write sprite

	jsr _write_sprite

	;;; next...

_next_channel
	ldy _current_channel
	dey
	bpl _main_loop

	rts




_write_sprite

	;;; write sprite positions

	ldy _current_channel
	ldx _oam_index_tbl,y
	lda _y_pos_tbl,y
	sta $0400,x
	sta $0404,x
	clc
	adc #8
	sta $0408,x
	sta $040c,x
	lda _pitch+1
	sta $0403,x
	sta $040b,x
	clc
	adc #8
	sta $0407,x
	sta $040f,x

	;;; write sprite attributes

	ldx _ghost_type_tbl,y
	lda $d308,x
	ldx _oam_index_tbl,y
	sta $0402,x
	sta $0406,x
	sta $040a,x
	sta $040e,x

	;;; write sprite patterns

	lda _ghost_type_tbl,y
	asl
	asl
	ora _duty
	tax
	lda $72
	and #8
	cmp #8
	lda $d2be,x
	adc #0
	asl
	asl
	rol _temp+1
	clc
	adc #$54
	sta _temp+0
	lda _temp+1
	and #1
	adc #$cc
	sta _temp+1
	ldx _oam_index_tbl,y
	ldy #0
	lda (_temp),y
	sta $0401,x
	iny
	lda (_temp),y
	sta $0405,x
	iny
	lda (_temp),y
	sta $0409,x
	iny
	lda (_temp),y
	sta $040d,x

	rts


_oam_index_tbl	.byte $40,$50,$60,$70
_y_pos_tbl	.byte [$00,$18,$30,$48]+$80
_ghost_type_tbl	.byte $06,$01,$02,$00



_get_pitch_noi
	lda mus_tr_note,x
	eor #$0f
	asl
	sec
	rol
	asl
	asl
	sta _pitch+1
	rts

_get_pitch
	lda _current_channel
	cmp #MUS_CHN_NOI
	beq _get_pitch_noi

	;;; get pitch offset

	ldy #0
	lda mus_tr_pattern_detune,x
	bpl +
	dey
+	sty _pitch+1
	asl
	rol _pitch+1

	clc
	adc mus_tr_pitch_lo,x
	sta _pitch+0
	lda _pitch+1
	adc mus_tr_pitch_hi,x
	sta _pitch+1

	lda _pitch+0
	clc
	adc mus_tr_toneporta_add_lo,x
	sta _pitch+0
	lda _pitch+1
	adc mus_tr_toneporta_add_hi,x
	sta _pitch+1

	;;; add note value

	lda mus_tr_arp,x
	bpl _calc_relative_arp
	cmp #$c0
	bcs _calc_relative_arp
	and #$3f
	bcc _calc_absolute_arp
_calc_relative_arp
	clc
	adc mus_tr_note,x
_calc_absolute_arp
	clc
	adc _pitch+1
	sta _pitch+1

	;;; shift the value to get a sprite x-pos

	lda _pitch+1
	;lsr
	sta _temp+1
	lda _pitch+0
	;ror
	sta _temp+0

	.rept 2
		asl _pitch+0
		rol _pitch+1
	.next

	lda _pitch+0
	sec
	sbc _temp+0
	sta _pitch+0
	lda _pitch+1
	sbc _temp+1
	clc
	adc #$10
	sta _pitch+1

	rts











	;;;;;;;;;;;;;;;;;;;;; rendering

sound_test_nt_data
	.text $20,$ab, "SOUND TEST",$ff

	.text $21,$24, "MUSIC NO.",$ff
	.text $21,$64, "SFX   NO.",$ff
	.text $21,$a4, "PCM   NO.",$ff

	.byte $ff




render_sound_id
	lda #$21
	sta $2006
	txa
	lsr
	ror
	ror
	ora #$2d
	sta $2006
	lda _hi,x
	pha
	lda _lo,x
	pha
	ldy sound_test_id,x
	lda _id_char_1,y
	sta $2007
	lda _id_char_2,y
	sta $2007
	lda #' '
	sta $2007
	sta $2007
	rts

_id_char_1
	.text "          1111111111"
_id_char_2
	.text "01234567890123456789"

_HANDLERS = [_mus,_sfx,_pcm]
_hi	.byte >([_HANDLERS]-1)
_lo	.byte <([_HANDLERS]-1)

_sfx
	ldx sfx_id_tbl,y
	gpl +
_mus
	ldx mus_id_tbl,y
+	ldy sound_test_name_index_tbl,x
	ldx #0
-	lda sound_test_names,y
	bmi +
	sta $2007
	inx
	iny
	gne -
+
	cpx #$0f
	bcs +
	lda #' '
-	sta $2007
	inx
	cpx #$0f
	bcc -
+	rts

_pcm
	ldx pcm_name_index_tbl,y
	ldy #0
-	lda pcm_names,x
	bmi +
	sta $2007
	iny
	inx
	gne -
+
	cpy #$0f
	bcs +
	lda #' '
-	sta $2007
	iny
	cpy #$0f
	bcc -
+	rts





sound_test_name_index_tbl
	.byte sound_test_names._00 - sound_test_names
	.byte sound_test_names._01 - sound_test_names
	.byte sound_test_names._02 - sound_test_names
	.byte sound_test_names._03 - sound_test_names
	.byte sound_test_names._04 - sound_test_names
	.byte sound_test_names._05 - sound_test_names
	.byte sound_test_names._06 - sound_test_names
	.byte sound_test_names._07 - sound_test_names
	.byte sound_test_names._08 - sound_test_names
	.byte sound_test_names._09 - sound_test_names
	.byte sound_test_names._0a - sound_test_names
	.byte sound_test_names._0b - sound_test_names
	.byte sound_test_names._0c - sound_test_names
	.byte sound_test_names._0d - sound_test_names
	.byte sound_test_names._0e - sound_test_names
	.byte sound_test_names._0f - sound_test_names
	.byte sound_test_names._10 - sound_test_names
	.byte sound_test_names._11 - sound_test_names
	.byte sound_test_names._12 - sound_test_names
	.byte sound_test_names._13 - sound_test_names
	.byte sound_test_names._14 - sound_test_names
	.byte sound_test_names._15 - sound_test_names
	.byte sound_test_names._16 - sound_test_names
	.byte sound_test_names._17 - sound_test_names
	.byte sound_test_names._18 - sound_test_names
	.byte sound_test_names._19 - sound_test_names

pcm_name_index_tbl
	.byte pcm_names._00 - pcm_names
	.byte pcm_names._01 - pcm_names


sound_test_names
_00	.text "PACPARK INTRO",$ff
_01	.text "BLOCK TOWN",$ff
_02	.text "PACMAN'S PARK",$ff
_03	.text "SANDBOX LAND",$ff
_04	.text "START",$ff
_05	.text "CREDITS",$ff
_06	.text "GAME OVER",$ff
_07	.text "SANDBOX INTRO",$ff
_08	.text "SELECT",$ff
_09	.text "WORLD SELECT",$ff
_0a	.text "JUNGLY STEPS",$ff
_0b	.text "JUNGLY INTRO",$ff
_0c	.text "NAME ENTRY",$ff
_0d	.text "ALL CLEAR",$ff
_0e	.text "DOT",$ff
_0f	.text "FRUIT",$ff
_10	.text "FRIGHT",$ff
_11	.text "DIE",$ff
_12	.text "GHOST EAT",$ff
_13	.text "POWER DOT",$ff
_14	.text "JUMP",$ff
_15	.text "LAND",$ff
_16	.text "COURAGE BONUS",$ff
_17	.text "EXTEND",$ff
_18	.text "ITEM APPEAR",$ff
_19	.text "CURSOR",$ff

pcm_names
_00	.text "APPLAUSE",$ff
_01	.text "ITEM APPEAR",$ff


id_max_tbl	.byte [size(mus_id_tbl),size(sfx_id_tbl),2]-1

mus_id_tbl	.byte $04,$01,$00,$02,$07,$03,$0b,$0a,$0d,$05,$06,$0c
sfx_id_tbl	.byte $08,$09,$0e,$0f,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19



	.endblock

	.endsection



	.section prg_f
get_volume_from_table
	lda #0
	jsr set_prg_bank._set
	lda mus_volume_tbl,y
	pha
	lda #3
	jsr set_prg_bank._set
	pla
	rts
	.endsection



