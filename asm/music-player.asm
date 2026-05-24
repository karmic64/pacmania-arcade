	
MUS_AMT_SONG_SLOTS = 4
MUS_AMT_TRACKS = 8

MUS_AMT_CHANNELS = 5

MUS_AMT_MACRO_SLOTS = MUS_AMT_TRACKS * 4


MUS_CHN_SQ1 = 0
MUS_CHN_SQ2 = 1
MUS_CHN_TRI = 2
MUS_CHN_NOI = 3
MUS_CHN_DMC = 4
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Variables
	
mus_zp = $fc
	
	
	.section ram_sram
	
	;;;;;; song slot variables
	
mus_ss_tempo	.fill MUS_AMT_SONG_SLOTS
mus_ss_groove_index	.fill MUS_AMT_SONG_SLOTS
mus_ss_tempo_timer	.fill MUS_AMT_SONG_SLOTS
	
	
	.align $10
	
	;;;;;; track variables
	
mus_tr_channel	.fill MUS_AMT_TRACKS
	
mus_tr_sequence	.fill MUS_AMT_TRACKS
mus_tr_sequence_index	.fill MUS_AMT_TRACKS
;mus_tr_sequence_repeat	.fill MUS_AMT_TRACKS

mus_tr_pattern_index	.fill MUS_AMT_TRACKS
mus_tr_pattern_repeat	.fill MUS_AMT_TRACKS
mus_tr_pattern_timer	.fill MUS_AMT_TRACKS
mus_tr_pattern_saved_duration	.fill MUS_AMT_TRACKS
mus_tr_pattern_delay	.fill MUS_AMT_TRACKS

mus_tr_note	.fill MUS_AMT_TRACKS
mus_tr_instrument	.fill MUS_AMT_TRACKS
mus_tr_pattern_volume	.fill MUS_AMT_TRACKS
mus_tr_pattern_detune	.fill MUS_AMT_TRACKS
	
mus_tr_pitch_lo	.fill MUS_AMT_TRACKS
mus_tr_pitch_hi	.fill MUS_AMT_TRACKS
mus_tr_toneporta_target	.fill MUS_AMT_TRACKS
mus_tr_toneporta_speed	.fill MUS_AMT_TRACKS
mus_tr_toneporta_add_lo	.fill MUS_AMT_TRACKS
mus_tr_toneporta_add_hi	.fill MUS_AMT_TRACKS

	;; macro variables
mus_mac_value
mus_tr_volume	.fill MUS_AMT_TRACKS
mus_tr_arp	.fill MUS_AMT_TRACKS
mus_tr_duty	.fill MUS_AMT_TRACKS
mus_tr_pitch	.fill MUS_AMT_TRACKS
	
	.endsection
	
	.section ram_sram

mus_mac_macro
mus_tr_volume_macro	.fill MUS_AMT_TRACKS
mus_tr_arp_macro	.fill MUS_AMT_TRACKS
mus_tr_duty_macro	.fill MUS_AMT_TRACKS
mus_tr_pitch_macro	.fill MUS_AMT_TRACKS

mus_mac_index
mus_tr_volume_macro_index	.fill MUS_AMT_TRACKS
mus_tr_arp_macro_index	.fill MUS_AMT_TRACKS
mus_tr_duty_macro_index	.fill MUS_AMT_TRACKS
mus_tr_pitch_macro_index	.fill MUS_AMT_TRACKS

mus_mac_timer
mus_tr_volume_macro_timer	.fill MUS_AMT_TRACKS
mus_tr_arp_macro_timer	.fill MUS_AMT_TRACKS
mus_tr_duty_macro_timer	.fill MUS_AMT_TRACKS
mus_tr_pitch_macro_timer	.fill MUS_AMT_TRACKS

	
	.endsection
	
	.section ram_sram

	;;;;;;;; Channel variables
	
mus_ch_track	.fill MUS_AMT_CHANNELS
mus_sq1_prv_hi	.byte ?
	.fill 3
mus_sq2_prv_hi	.byte ?
	
	.endsection
	
	
	
	
	.section mus_code
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Reset routine
	
mus_reset
	ldx #$40
	stx $4017
	
	lda #$00
	sta $4015
	
	ldx #$0f
	stx $4015
	;sta $4011
	
	ldy #$30
	sty $4000
	sty $4004
	sty $400c
	stx $4001
	stx $4005
	stx $4003
	stx $4007
	stx $400f
	stx mus_sq1_prv_hi
	stx mus_sq2_prv_hi
	
_clear_playback_vars
	.for i=0, i<MUS_AMT_SONG_SLOTS, i=i+1
		sta mus_ss_tempo+i
	.next
	
	.for i=0, i<MUS_AMT_TRACKS, i=i+1
		sta mus_tr_pattern_index+i
	.next
	
	rts
	
	
	
	
mus_init_song
	lda mus_song_ptr_tbl_lo,y
	sta mus_zp+0
	lda mus_song_ptr_tbl_hi,y
	sta mus_zp+1
	lda mus_song_tempo_tbl,y
	sta mus_ss_tempo,x
	
	lda #$00
	sta mus_ss_groove_index,x
	lda #$ff
	sta mus_ss_tempo_timer,x
	
	lda mus_song_slot_first_track_tbl + 1,x
	sta mus_zp+2
	lda mus_song_slot_first_track_tbl,x
	tax
	ldy #0
_song_slot_init_loop
	lda (mus_zp),y
	bmi +
	sta mus_tr_channel,x
	iny
	lda (mus_zp),y
	sta mus_tr_sequence,x
	
	lda #0
	sta mus_tr_sequence_index,x
	;sta mus_tr_sequence_repeat,x
	sta mus_tr_pattern_repeat,x
	sta mus_tr_pattern_detune,x
	
	sta mus_tr_volume_macro,x
	sta mus_tr_arp_macro,x
	sta mus_tr_duty_macro,x
	sta mus_tr_pitch_macro,x
	
	sta mus_tr_duty,x
	
	sta mus_tr_toneporta_add_lo,x
	sta mus_tr_toneporta_add_hi,x
	
	lda #$ff
	sta mus_tr_note,x
	sta mus_tr_toneporta_target,x
	
	lda #2
	sta mus_tr_pattern_index,x
	lsr
	sta mus_tr_pattern_timer,x
	lda #$0f
	sta mus_tr_pattern_volume,x
	sta mus_tr_volume,x
	
	inx
	iny
	gne _song_slot_init_loop
	
-	lda #0
	sta mus_tr_pattern_index,x
	inx
+	cpx mus_zp+2
	bcc -
+	
	rts
	
	
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Play routine
	
mus_play
	
	lda #$ff
	.for i = 0, i<MUS_AMT_CHANNELS, i=i+1
		sta mus_ch_track+i
	.next
	
	
	;;;;;;;;;;;;;;; handle song slots
	
	ldx #MUS_AMT_SONG_SLOTS-1
_song_slot_loop
	
	lda mus_ss_tempo,x
	beq _song_slot_inactive
	bpl _ss_no_groove
	asl
	tay
	lda mus_groove_ptr_tbl+0,y
	sta mus_zp+0
	lda mus_groove_ptr_tbl+1,y
	sta mus_zp+1
	ldy mus_ss_groove_index,x
	lda (mus_zp),y
	bne +
	lda #0
	tay
	sta mus_ss_groove_index,x
	lda (mus_zp),y
+	
_ss_no_groove
	inc mus_ss_tempo_timer,x
	cmp mus_ss_tempo_timer,x
	bne +
	lda #0
	sta mus_ss_tempo_timer,x
	inc mus_ss_groove_index,x
+	
	
_song_slot_inactive
	
	dex
	bpl _song_slot_loop
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;; Handle macros
	
	ldx #MUS_AMT_MACRO_SLOTS - 1
_macro_loop
	
	;; channel active?
	
	ldy mus_macro_track_tbl,x
	lda mus_tr_pattern_index,y
	beq _macro_inactive
	lda mus_tr_note,y
	bmi _macro_inactive
	lda mus_tr_channel,y
	cmp #MUS_CHN_DMC
	beq _macro_inactive
	
	
	;; get macro
	
	lda mus_mac_timer,x
	beq _macro_not_waiting
	dec mus_mac_timer,x
	jmp _macro_inactive
_macro_not_waiting
	
	ldy mus_mac_macro,x
	beq _macro_inactive
	lda mus_macro_ptr_tbl_lo - 1,y
	sta mus_zp+0
	lda mus_macro_ptr_tbl_hi - 1,y
	sta mus_zp+1
	
	lda mus_mac_index,x
	beq _macro_inactive
	cmp mus_macro_end_offs_tbl - 1,y
	bne _macro_not_end
	lda mus_macro_loop_offs_tbl - 1,y
	beq _macro_set_index_a
_macro_not_end
	
	tay
	lda (mus_zp),y
	bmi _macro_set_value
	cmp #$41
	bcc _macro_set_value
	and #$3f
	adc #$00
	sta mus_mac_timer,x
	iny
	lda (mus_zp),y
_macro_set_value
	sta mus_mac_value,x
	iny
	tya
_macro_set_index_a
	sta mus_mac_index,x
	
_macro_inactive
	dex
	bpl _macro_loop
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Handle tracks
	
	ldx #MUS_AMT_TRACKS-1
_track_loop
	lda mus_tr_pattern_index,x
	beq _next_track
	lda mus_tr_note,x
	bmi +
	lda mus_tr_channel,x
	cmp #MUS_CHN_DMC
	bne _do_track
	jmp _track_do_channel
+	jmp _no_sound
_next_track
	dex
	bpl _track_loop
	
_done_tracks
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Mute unused channels
	
	ldx #$30
	lda mus_ch_track+0
	bpl +
	stx $4000
+	lda mus_ch_track+1
	bpl +
	stx $4004
+	lda mus_ch_track+2
	bpl +
	ldy #$80
	sty $4008
+	lda mus_ch_track+3
	bpl +
	stx $400c
+	lda mus_ch_track+4
	bpl +
	ldy #$0f
	sty $4015
+	
	rts
	
	
	
	
	;;;;;;;;;;;;;;;;;; Main track handler
	
_do_track
	
	;;;;;;;;;;;;;; Handle effects
	
	;; set pitch from macro
	
	lda mus_tr_pitch_macro,x
	beq _no_macro_pitch
	lda mus_tr_pitch_macro_index,x
	beq _no_macro_pitch
	
	ldy #0
	lda mus_tr_pitch,x
	bpl +
	dey
+	sty mus_zp+1
	
	.rept 2
		asl
		rol mus_zp+1
	.next
	sta mus_zp
	
	ldy mus_tr_instrument,x
	lda mus_ins_pitch_is_relative_tbl,y
	bne _add_macro_pitch
	
	lda mus_zp
	sta mus_tr_pitch_lo,x
	lda mus_zp+1
	jmp _set_macro_pitch_hi
	
_add_macro_pitch
	lda mus_zp
	clc
	adc mus_tr_pitch_lo,x
	sta mus_tr_pitch_lo,x
	lda mus_zp+1
	adc mus_tr_pitch_hi,x
_set_macro_pitch_hi
	sta mus_tr_pitch_hi,x
	
_no_macro_pitch
	
	
	
	;; do toneportamento
	
	lda mus_tr_toneporta_target,x
	bmi _no_toneporta
	sec	;get hi-add target
	sbc mus_tr_note,x
	beq _toneporta_null
	sta mus_zp
	
	lda #0
	sta mus_zp+2
	lda mus_tr_toneporta_speed,x
	.rept 3
		asl
		rol mus_zp+2
	.next
	sta mus_zp+1
	
	bit mus_zp
	bmi _toneporta_down
	
_toneporta_up
	clc
	adc mus_tr_toneporta_add_lo,x
	sta mus_tr_toneporta_add_lo,x
	lda mus_zp+2
	adc mus_tr_toneporta_add_hi,x
	bmi _toneporta_set_add_hi
	cmp mus_zp
	bcc _toneporta_set_add_hi
	gcs _toneporta_done
	
_toneporta_down
	lda mus_tr_toneporta_add_lo,x
	sec
	sbc mus_zp+1
	sta mus_tr_toneporta_add_lo,x
	lda mus_tr_toneporta_add_hi,x
	sbc mus_zp+2
	bpl _toneporta_set_add_hi
	cmp mus_zp
	bcs _toneporta_set_add_hi
	
_toneporta_done
	lda mus_tr_toneporta_target,x
	sta mus_tr_note,x
_toneporta_null
	lda #$ff
	sta mus_tr_toneporta_target,x
	lda #0
	sta mus_tr_toneporta_add_lo,x
_toneporta_set_add_hi
	sta mus_tr_toneporta_add_hi,x
	
_no_toneporta
	
	
	
	
	
	;;;;;;;;;;;;;;; Output sound
	
_track_do_channel
	
	ldy mus_tr_channel,x
	lda mus_ch_track,y
	bpl _no_sound
	txa
	sta mus_ch_track,y
	
	lda mus_channel_handler_ptr_tbl_hi,y
	pha
	lda mus_channel_handler_ptr_tbl_lo,y
	pha

	;;;;;;;;;;; calc output period

	cpy #MUS_CHN_NOI
	bcs _no_calc_sound_period
	
	;; get full pitch offset
	
	ldy #0
	lda mus_tr_pattern_detune,x
	bpl +
	dey
+	sty mus_zp+3
	asl
	rol mus_zp+3
	
	clc
	adc mus_tr_pitch_lo,x
	sta mus_zp+2
	lda mus_zp+3
	adc mus_tr_pitch_hi,x
	sta mus_zp+3
	
	lda mus_zp+2
	clc
	adc mus_tr_toneporta_add_lo,x
	sta mus_zp+2
	lda mus_zp+3
	adc mus_tr_toneporta_add_hi,x
	sta mus_zp+3
	
	;; get note period offset by pitch
	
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
	adc mus_zp+3
	tay
	lda mus_period_tbl_lo,y
	sta mus_zp+0
	sec
	sbc mus_period_tbl_lo + 1,y	;no period difference is > $ff so we don't need a high byte
	sta mus_zp+3
	lda mus_period_tbl_hi,y
	sta mus_zp+1
	
	lda #0
	.rept 8
		lsr mus_zp+2
		bcc +
		adc mus_zp+3
+		ror
	.next
	sta mus_zp+2
	
	lda mus_zp+0
	sec
	sbc mus_zp+2
	sta mus_zp+0
	bcs +
	dec mus_zp+1
+	
_no_calc_sound_pitch_lo
	
	
_no_calc_sound_period

	;;;;;;; calc output volume and dispatch on channel
	
	lda mus_tr_pattern_volume,x
	asl
	asl
	asl
	asl
	ora mus_tr_volume,x
	tay
	lda mus_volume_tbl,y
	
	ldy mus_tr_pattern_index+6	;ghost sound thing
	beq +
	cpx #5
	bcs +
	lsr
	;sta mus_zp+2
	;lsr
	;adc mus_zp+2
+	
	rts
_after_channel
	
_no_sound
	
	
	
	;;;;;;;;;;;;;; Process sequence and pattern
	
	ldy mus_track_song_slot_tbl,x
	lda mus_ss_tempo_timer,y
	bne _no_tempo_tick
	dec mus_tr_pattern_timer,x
_no_tempo_tick
	
	lda mus_tr_pattern_delay,x	;if delaying, wait until delay is done, otherwise wait for timer = 0
	beq _pattern_not_delaying
	dec mus_tr_pattern_delay,x
	beq _do_sequence
	gne _no_sequence
	
_pattern_not_delaying
	lda mus_tr_pattern_timer,x
	bne _no_sequence
	lda mus_ss_tempo_timer,y
	bne _no_sequence
	
	
	;;;;; Sequence handler
_do_sequence
	ldy mus_tr_sequence,x
	lda mus_seq_ptr_tbl_lo,y
	sta mus_zp+2
	lda mus_seq_ptr_tbl_hi,y
	sta mus_zp+3
	ldy mus_tr_sequence_index,x
	lda (mus_zp+2),y
	bmi _get_pattern
	cmp #$7f
	bcc _sequence_jump
	
_sequence_stop
	lda #0
	sta mus_tr_pattern_index,x
	geq _next_track
	
_sequence_jump
	asl
	sta mus_tr_sequence_index,x
	tay
	lda (mus_zp+2),y
	
_get_pattern
	sta mus_zp+1
	iny
	lda (mus_zp+2),y
	sta mus_zp+0
	
	
	;;;;;; Pattern handler
	ldy mus_tr_pattern_index,x
	lda (mus_zp),y
	iny
	cmp #$f8
	beq _pattern_eff_duty
	bcc _pattern_no_delay
	and #$07
	sta mus_tr_pattern_delay,x
	inc mus_tr_pattern_index,x
	gne _no_sequence
	
_pattern_eff_duty
	lda (mus_zp),y
	iny
	sta mus_tr_duty,x
	lda (mus_zp),y
	iny
	
_pattern_no_delay
	cmp #$f7
	bne _pattern_no_detune
	lda (mus_zp),y
	iny
	sta mus_tr_pattern_detune,x
	lda (mus_zp),y
	iny
	
_pattern_no_detune
	cmp #$d0
	bcc _pattern_no_instrument
	sbc #$d0
	cmp #$26
	bcc _pattern_short_instrument
	lda (mus_zp),y
	iny
_pattern_short_instrument
	sta mus_tr_instrument,x
	
	sty mus_zp+3
	tay
	lda mus_ins_volume_macro_tbl,y
	sta mus_tr_volume_macro,x
	lda mus_ins_arp_macro_tbl,y
	sta mus_tr_arp_macro,x
	lda mus_ins_duty_macro_tbl,y
	sta mus_tr_duty_macro,x
	lda mus_ins_pitch_macro_tbl,y
	sta mus_tr_pitch_macro,x
	ldy mus_zp+3
	
	lda (mus_zp),y
	iny
	
_pattern_no_instrument
	cmp #$c0
	bcc _pattern_no_volume
	and #$0f
	sta mus_tr_pattern_volume,x
	lda (mus_zp),y
	iny
	
_pattern_no_volume

	;;;;; Pattern duration
	sta mus_zp+2
	cmp #$80
	bcc _pattern_table_duration
	cmp #$a0
	bcc _pattern_get_duration
_pattern_recall_duration
	lda mus_tr_pattern_saved_duration,x
	clc
	gcc _pattern_got_duration
_pattern_get_duration
	lda (mus_zp),y
	sta mus_tr_pattern_saved_duration,x
	iny
	gne _pattern_got_duration
_pattern_table_duration
	and #$60
	asl
	asl
	rol
	rol
	sty mus_zp+3
	ldy #0
	ora (mus_zp),y
	tay
	lda mus_duration_tbl,y
	ldy mus_zp+3
_pattern_got_duration
	adc mus_tr_pattern_timer,x
	sta mus_tr_pattern_timer,x
	
	
	;;;;; Pattern note
	lda mus_zp+2
	and #$1f
	cmp #$1c
	bcc _pattern_normal_note
	beq _pattern_toneporta_note
	cmp #$1e
	beq _pattern_get_note
	bcs _pattern_blank_note
	
_pattern_cut_note
	lda #$ff
	sta mus_tr_note,x
	gmi _pattern_done_note
	
_pattern_toneporta_note
	lda (mus_zp),y
	iny
	sta mus_tr_toneporta_speed,x
	lda (mus_zp),y
	iny
	sta mus_tr_toneporta_target,x
	gpl _pattern_done_note
	
_pattern_get_note
	lda (mus_zp),y
	iny
	gne _pattern_got_note
	
_pattern_normal_note
	sty mus_zp+3
	ldy #1
	;clc
	adc (mus_zp),y
	ldy mus_zp+3
_pattern_got_note
	sta mus_tr_note,x
	
	lda #1
	sta mus_tr_volume_macro_index,x
	sta mus_tr_arp_macro_index,x
	sta mus_tr_duty_macro_index,x
	sta mus_tr_pitch_macro_index,x
	
	lsr
	sta mus_tr_volume_macro_timer,x
	sta mus_tr_arp_macro_timer,x
	sta mus_tr_duty_macro_timer,x
	sta mus_tr_pitch_macro_timer,x
	
	sta mus_tr_arp,x
	sta mus_tr_pitch,x
	sta mus_tr_pitch_lo,x
	sta mus_tr_pitch_hi,x
	
	sta mus_tr_toneporta_add_lo,x
	sta mus_tr_toneporta_add_hi,x
	
	lda #$0f
	sta mus_tr_volume,x
	
	lda #$ff
	sta mus_tr_toneporta_target,x
	
_pattern_blank_note
_pattern_done_note
	
	
	;;;;;;; Pattern control
	lda (mus_zp),y
	cmp #$fe
	bcc _pattern_no_control
	bne _pattern_end
	
	iny
	lda mus_tr_pattern_repeat,x
	bne _pattern_is_repeating
	lda (mus_zp),y
	sta mus_tr_pattern_repeat,x
	iny
	gne _pattern_set_repeat_index
	
_pattern_is_repeating
	iny ;skip repeat count byte
	dec mus_tr_pattern_repeat,x
	beq _pattern_repeat_done
_pattern_set_repeat_index
	lda (mus_zp),y
	jmp _pattern_set_index_a
	
_pattern_repeat_done
	iny
	lda (mus_zp),y
	cmp #$ff
	bne _pattern_no_control
_pattern_end
	ldy #2
	inc mus_tr_sequence_index,x
	inc mus_tr_sequence_index,x
_pattern_no_control
	tya
_pattern_set_index_a
	sta mus_tr_pattern_index,x
	
	
_no_sequence
	
	
	
	jmp _next_track
	
	
	
	
	.endsection
	
	;;;;;;;;;;;;;;;;;;;;;; Channel handlers
	
	.section mus_data
	
MUS_CHANNEL_HANDLERS = [mus_do_sq1,mus_do_sq2,mus_do_tri,mus_do_noi,mus_do_dmc]
mus_channel_handler_ptr_tbl_lo	.byte <(MUS_CHANNEL_HANDLERS - 1)
mus_channel_handler_ptr_tbl_hi	.byte >(MUS_CHANNEL_HANDLERS - 1)

	.endsection
	
	
	.section mus_code
	
	;;;;; Squares
	
mus_do_sq1
	ldy #0
	geq mus_do_sq
mus_do_sq2
	ldy #4
mus_do_sq
	sta mus_zp+2
	lda mus_tr_duty,x
	and #3
	lsr
	ror
	ror
	ora #$30
	ora mus_zp+2
	sta $4000,y
	
	lda mus_zp+0
	sta $4002,y
	lda mus_zp+1
	cmp mus_sq1_prv_hi,y
	beq +
	sta $4003,y
	sta mus_sq1_prv_hi,y
+	jmp mus_play._after_channel


	;;;;;; Triangle
	
mus_do_tri
	ora #$80
	sta $4008
	
	lda mus_zp+0
	sta $400a
	lda mus_zp+1
	sta $400b
	jmp mus_play._after_channel
	
	
	;;;;;;; Noise
	
mus_do_noi
	ora #$30
	sta $400c
	
	lda mus_tr_duty,x
	and #1
	lsr
	ror
	ora mus_tr_note,x
	sta $400e
	jmp mus_play._after_channel
	
	
	
	;;;;;;; DMC
	
mus_do_dmc
	
	lda mus_tr_note,x
	cmp #$10
	bcs _no
	ldy #$0f
	sty $4015
	ora #$10
	sta mus_tr_note,x
	sta $4010
	lda #$40
	sta $4011
	ldy mus_tr_instrument,x
	lda mus_samp_address_tbl,y
	sta $4012
	lda mus_samp_length_tbl,y
	sta $4013
	lda #$1f
	sta $4015
_no
	jmp mus_play._after_channel
	
	
	.endsection
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; Other data
	
	.section mus_data
	
	
mus_song_slot_first_track_tbl
	.byte 0,5,6,7,8
	
mus_track_song_slot_tbl
	.fill 5,0
	.byte 1,2,3
	
mus_macro_track_tbl	.for i = 0, i < MUS_AMT_MACRO_SLOTS, i=i+1
		.byte i % MUS_AMT_TRACKS
	.next
	
	
	.endsection
	
	
	
	
	
	
	
	
	
	