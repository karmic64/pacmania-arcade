	
	.enc "8x8-font"
	
	

	#add_custom OPTIONS,options_menu.options_menu_main
	#add_nmi_handler OPTIONS,options_menu.options_nmi_handler
	
	
	
	.section prg_6
	
options_menu	.block

	.virtual custom_zp_end
options_menu_fade_timer	.byte ?
options_menu_cursor	.byte ?

options_menu_sprite_sin_index	.byte ?
	.endv

options_menu_main

	;;; set chr banks
	
	jsr set_default_chr_banks
	
	;;; render nametable
	
	jsr clear_nametables
	
	ldy #0
_nt_init_loop
	lda options_menu_nt_data,y
	beq _nt_init_done
	sta $2006
	iny
	lda options_menu_nt_data,y
	sta $2006
	iny
	ldx options_menu_nt_data,y
-	iny
	lda options_menu_nt_data,y
	sta $2007
	dex
	bne -
	iny
	gne _nt_init_loop
	
_nt_init_done
	
	ldx #size(settings)-1
-	txa
	pha
	jsr options_menu_render_option
	pla
	tax
	dex
	bpl -
	
	
	;;; start main
	
	lda #0
	sta options_menu_cursor
	
	sta options_menu_fade_timer

	lda #<options_menu_palette
	ldx #>options_menu_palette
	jsr init_custom_palette_fade_in
	
	lda #NMI_HANDLER_OPTIONS
	sta nmi_handler_id
	
	jmp nmi._exit
	
	
	;;;;;;;;;;;;;;;;;;; nmi handler
	
options_nmi_handler
	
	;;;;;;;;;;;;;;; rendering tasks
	
	ldx options_menu_cursor
	cpx #size(settings)
	bcs +
	jsr options_menu_render_option
+	
	jsr nmi_handle_custom
	jsr clear_oam
	
	;;;;;;;;;;;;;;; palette fading
	
	lda options_menu_fade_timer
	beq +
	dec options_menu_fade_timer
	bne +
	lda #$0c
	sta custom_palette_fade_speed
+	
	
	jsr custom_palette_fade
	jsr exit_custom_on_fadeout_done
	
	
	
	;;;;;;;;;;;;;;;; spinny sprites
	
	ldx #2
_spinny_sprite_loop
	lda options_menu_sprite_sin_index
	clc
	adc options_menu_sin_offset_tbl,x
	tay
	lda custom_sin_tbl,y
	lsr
	sta custom_temp
	tya
	clc
	adc #$40
	tay
	lda custom_sin_tbl,y
	lsr
	lsr
	lsr
	sta custom_temp+1
	
	ldy options_menu_sprite_index_tbl,x
	
	lda options_menu_sprite_0_tbl,x
	sta $0401,y
	lda options_menu_sprite_1_tbl,x
	sta $0405,y
	lda options_menu_sprite_2_tbl,x
	sta $0409,y
	lda options_menu_sprite_3_tbl,x
	sta $040d,y
	
	lda options_menu_sprite_attrib_tbl,x
	sta $0402,y
	sta $0406,y
	sta $040a,y
	sta $040e,y
	
	lda custom_temp+1
	clc
	adc #$14
	sta $0400,y
	sta $0404,y
	adc #$08
	sta $0408,y
	sta $040c,y
	
	lda custom_temp
	clc
	adc #$38
	sta $0403,y
	sta $040b,y
	adc #$08
	sta $0407,y
	sta $040f,y
	
	dex
	bpl _spinny_sprite_loop
	
	lda options_menu_sprite_sin_index
	clc
	adc #3
	sta options_menu_sprite_sin_index
	
	
	
	;;;;;;;;;;;;;;;; cursor
	
	ldx options_menu_cursor
	
	lda options_menu_fade_timer
	bne _cursor_disabled
	ldy custom_palette_fade_speed
	dey
	bpl _cursor_disabled

	;; select?

	lda $09
	and #$04
	beq _no_select
	lda #CUSTOM_SOUND_TEST
	sta custom_exit_to
	lda #$0c
	sta custom_palette_fade_speed
	gne _cursor_disabled
_no_select
	
	;; up/down
	
	lda $09
	and #$34
	beq _no_up_down
	and #$10
	beq _down
	
_up
	dex
	bpl _up_down_done
	ldx #size(settings) + 1
	gne _up_down_done
	
_down
	inx
	cpx #size(settings) + 2
	bcc _up_down_done
	ldx #0
	
_up_down_done
	stx options_menu_cursor
	
	lda #$0b
	jsr $df57
	
_no_up_down
	
	
	;; left-right
	
	cpx #size(settings)
	bcs _no_left_right
	lda $09
	and #$c3
	beq _no_left_right
	
	ldy settings,x
	
	and #$42
	beq _right
	
_left
	dey
	bpl _left_right_set
	ldy options_menu_option_max_tbl,x
	gpl _left_right_set
	
_right
	tya
	cmp options_menu_option_max_tbl,x
	iny
	bcc _left_right_set
	ldy #0
	
_left_right_set
	tya
	sta settings,x
	
	lda #$0b
	jsr $df57
	
_no_left_right
	
	
	;; selecting
	
	cpx #size(settings)
	bcc _no_selecting
	
	lda $09
	and #$09
	beq _no_selecting
	
	cpx #size(settings)
	bne _no_save
	
	inc nvram_signature
	
	ldx #size(settings)-1
-	lda settings,x
	sta nvram_settings,x
	dex
	bpl -
	
	dec nvram_signature
	
_no_save
	lda #$08
	jsr $df45
	
	lda #$14
	sta options_menu_fade_timer
	
	ldx options_menu_cursor
	
_no_selecting
	
	
_cursor_disabled
	
	
	;; draw sprite
	
	lda options_menu_option_y_tbl,x
	ldy options_menu_option_x_tbl,x
	jsr setup_cursor_sprite


	
	
	;;;;;;;;;;;;;;;; done
	
	lda #$1e
	sta $05
	
	jmp nmi._exit
	
	
	
	
	
	;;;;;;;;;
	
options_menu_render_option
	lda _ppu_hi,x
	sta $2006
	lda _ppu_lo,x
	sta $2006
	
	lda _hi,x
	pha
	lda _lo,x
	pha
	lda settings,x
	rts
	
	
_ppu_hi	.byte $21,$21,$21,$21,$22,$22,$22
_ppu_lo	.byte $32,$72,$b2,$f2,$32,$72,$b2

_ROUTINES = [_region,_lives,_extend,_rank,_length,_toggle,_toggle]
_lo	.byte <_ROUTINES-1
_hi	.byte >_ROUTINES-1

_region
	tay
	lda _region_tbl_0,y
	sta $2007
	lda _region_tbl_1,y
	sta $2007
	lda _region_tbl_2,y
	sta $2007
	lda _region_tbl_3,y
	sta $2007
	lda _region_tbl_4,y
	sta $2007

	ldx #settings.length - settings
	jmp options_menu_render_option

_lives
	clc
	adc #'1'
	sta $2007
	rts
	
_extend
	tay
	lda _extend_tbl_0,y
	sta $2007
	lda _extend_tbl_1,y
	sta $2007
	lda _extend_tbl_2,y
	sta $2007
	lda _extend_tbl_3,y
	sta $2007
	lda _extend_tbl_4,y
	sta $2007
	lda _extend_tbl_5,y
	sta $2007
	lda _extend_tbl_6,y
	sta $2007
	rts
	
_rank
	clc
	adc #'A'
	sta $2007
	rts
	
_length
	ldy settings.region
	beq +
	clc
	adc #3
+
	tay
	lda _length_tbl_0,y
	sta $2007
	lda _length_tbl_1,y
	sta $2007
	lda _length_tbl_2,y
	sta $2007
	lda _length_tbl_3,y
	sta $2007
	lda _length_tbl_4,y
	sta $2007
	lda _length_tbl_5,y
	sta $2007
	lda _length_tbl_6,y
	sta $2007
	lda _length_tbl_7,y
	sta $2007
	rts
	
_toggle
	tay
	lda #'O'
	sta $2007
	lda _toggle_tbl_0,y
	sta $2007
	lda _toggle_tbl_1,y
	sta $2007
	rts


	;(read these in columns)
_region_tbl_0	.text "UJ"
_region_tbl_1	.text "SA"
_region_tbl_2	.text "AP"
_region_tbl_3	.text " A"
_region_tbl_4	.text " N"
	
_extend_tbl_0	.text "511N"
_extend_tbl_1	.text "005O"
_extend_tbl_2	.text "000T"
_extend_tbl_3	.text "000H"
_extend_tbl_4	.text "000I"
_extend_tbl_5	.text " 00N"
_extend_tbl_6	.text "   G"
	
_length_tbl_0	.text "17E21E"
_length_tbl_1	.text "9 N31N"
_length_tbl_2	.text " RD  D"
_length_tbl_3	.text "ROLRRL"
_length_tbl_4	.text "OUEOOE"
_length_tbl_5	.text "UNSUUS"
_length_tbl_6	.text "NDSNNS"
_length_tbl_7	.text "D  DD "
	
_toggle_tbl_0	.text "NF"
_toggle_tbl_1	.text " F"
	
	
	
	
	
	
	
options_menu_nt_data
	.byte $20,$aa, 12
	.text "GAME OPTIONS"	

	.byte $21,$26, 6
	.text "REGION"
	
	.byte $21,$66, 6
	.text "PACMAN"
	
	.byte $21,$a6, 6
	.text "EXTEND"
	
	.byte $21,$e6, 4
	.text "RANK"
	
	.byte $22,$26, 8
	.text "GAME END"
	
	.byte $22,$66, 6
	.text "SELECT"
	
	.byte $22,$a6, 8
	.text "CONTINUE"
	
	.byte $23,$0a, 13
	.text "SAVE AND QUIT"
	
	.byte $23,$47, 19
	.text "QUIT WITHOUT SAVING"
	
	.byte 0
	
	
options_menu_palette
	.byte $0f
	.byte $1c,$28,$20
	.fill 3*3,$0f
	.byte $20,$16,$25
	.byte $20,$2b,$14
	.byte $20,$02,$21
	.byte $20,$0f,$27
	
	
	
	
options_menu_sprite_index_tbl
	.byte $40,$50,$60
	
options_menu_sin_offset_tbl
	.byte 0,$80,$a0
	
options_menu_sprite_0_tbl
	.byte $da,$88,$8c
options_menu_sprite_1_tbl
	.byte $db,$89,$8d
options_menu_sprite_2_tbl
	.byte $fa,$ba,$bc
options_menu_sprite_3_tbl
	.byte $fb,$bb,$bd
	
options_menu_sprite_attrib_tbl
	.byte $03,$00,$00
	
	
	
	
options_menu_option_max_tbl
	.byte 1,4,3,3,2,1,1
	
options_menu_option_x_tbl
	.fill size(settings),$1c
	.byte $3c,$24
	
options_menu_option_y_tbl
	.byte $43,$53,$63,$73,$83,$93,$a3
	.byte $bb,$cb
	
	

	.bend
	
	.endsection
	
	