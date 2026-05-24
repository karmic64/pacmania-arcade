	
	.enc "8x8-font"
	.cdef " ?",$00
	.cdef "AZ",$21


	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; chr-rom patches

patch_filmstrip_chr	.macro
	.binary "../Pac-Mania (Tengen) [!].nes",$15590,8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$15790,8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$15990,8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$15b90,8*$10
	.endm

	;; filmstrip
	* = CHR_ROM_BASE + $2400
	#patch_filmstrip_chr

	;; 8x8 font
	* = CHR_ROM_BASE + $2000
	.binary "../out/8x8-font.chr",0,$400
	* = CHR_ROM_BASE + $2640
	.binary "../out/8x8-font.chr",$400

	;; 8x16 font
	.binary "../pacmania_improvement.nes",$15130,$30
	.binary "../pacmania_improvement.nes",$15170,$80
	.binary "../pacmania_improvement.nes",$15330,$20
	.binary "../pacmania_improvement.nes",$15370,$10
	.binary "../pacmania_improvement.nes",$15390,$30

	.byte %11001000	;lower part of the "I"
	.byte %11001110
	.byte %00000011
	.fill 5,$ff
	.byte %00111000
	.byte %11111110
	.byte %11111110
	.fill 5,$00

















	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; custom-bank routines


CUSTOM_ZP_MAX = $70



CUSTOM_PALETTE_SIZE = 1+(8*3)
	
	
	.virtual $14
custom_temp	.fill 8

custom_id	.byte ?

custom_music_init_flag	.byte ?
	
custom_palette
_bg	.byte ?
_bg_0	.fill 3
_bg_1	.fill 3
_bg_2	.fill 3
_bg_3	.fill 3
_spr_0	.fill 3
_spr_1	.fill 3
_spr_2	.fill 3
_spr_3	.fill 3

custom_palette_fade_src	.word ?
custom_palette_fade_level	.byte ?
custom_palette_fade_speed	.byte ?

custom_exit_to	.byte ?
	
custom_zp_end
	.endv
	
	
	
	.section prg_f

enter_custom
	lda current_prg_bank
	pha
	lda #3
	jsr set_prg_bank._set
	jsr enter_custom_sub
	pla
	jmp set_prg_bank._set

	.endsection



cur_custom_id	:= 0

add_custom	.segment

CUSTOM_\1 = cur_custom_id
cur_custom_id += 1

	.section prg_6
	.section custom_init_tbl_lo
	.byte <(\2)
	.endsection

	.section custom_init_tbl_hi
	.byte >(\2)
	.endsection
	.endsection

	.endm




	
	.section prg_6

	#add_nmi_handler INIT_CUSTOM, nmi_init_custom
	#add_nmi_handler EXIT_CUSTOM, exit_custom_sub

enter_custom_sub
	jsr exit_custom_on_fadeout_done._exit_to
	jmp *


nmi_init_custom
	jsr init_custom
	lda #$ff
	sta custom_music_init_flag

	ldx custom_id
	lda custom_init_tbl_lo,x
	sta custom_temp+0
	lda custom_init_tbl_hi,x
	sta custom_temp+1
	jmp (custom_temp+0)

custom_init_tbl_lo	.dsection custom_init_tbl_lo
custom_init_tbl_hi	.dsection custom_init_tbl_hi




exit_custom_sub

	.rept 6
		pla
	.next

	jsr write_custom_palette
	lda #NMI_HANDLER_NORMAL
	sta nmi_handler_id
	dec nmi_in_nmi_flag

init_custom
	lda #0
	sta $f002
	cli
	sta $05
	sta $06
	sta $07
	lda #$88
	sta $04
	jsr $ebf8
	lda #$ff
	sta custom_exit_to
	jmp mus_play_bank

	


nmi_handle_custom
	
	lda $05
	and #$18
	beq +
	jsr write_custom_palette
+	
	
	lda $05
	and #$10
	beq +
	lda #4
	sta $4014
+	
	jsr $ebf8

	lda custom_music_init_flag
	bmi +
	jsr $df45
	lda #$ff
	sta custom_music_init_flag
+
	jsr mus_play_bank
	
	cli
	
	jmp $eb5a









write_custom_palette
	lda #$3f
	sta $2006
	lda #$00
	sta $2006
	ldx custom_palette._bg
	.for i=0,i<8,i=i+1
		stx $2007
		.for j=0,j<3,j=j+1
			lda custom_palette+(i*3)+j+1
			sta $2007
		.next
	.next
	rts
	
	
	;;;;;

init_custom_palette_fade_in
	sta custom_palette_fade_src+0
	stx custom_palette_fade_src+1

	lda #$ff
	sta custom_palette_fade_level
	lda #$f4
	sta custom_palette_fade_speed

	jmp write_custom_faded_palette


	
custom_palette_fade
	lda custom_palette_fade_speed
	beq write_custom_faded_palette._no_palette_fade
	clc
	adc custom_palette_fade_level
	
	ldy custom_palette_fade_speed
	bmi _pal_fade_in_check
	bcc _pal_fade_set
_pal_fade_out_max
	lda #0
	sta custom_palette_fade_speed
	lda #$ff
	gmi _pal_fade_set
	
_pal_fade_in_check
	bcs _pal_fade_set
_pal_fade_in_max
	lda #0
	sta custom_palette_fade_speed
_pal_fade_set
	sta custom_palette_fade_level
	
write_custom_faded_palette
	lda custom_palette_fade_level
	lsr
	lsr
	and #$30
	sta custom_temp
	
	ldy #CUSTOM_PALETTE_SIZE-1
-	lda (custom_palette_fade_src),y
	sec
	sbc custom_temp
	bcs +
	lda #$0f
+	sta custom_palette,y
	dey
	bpl -
_no_palette_fade
	rts




exit_custom_on_fadeout_done
	ldy custom_palette_fade_level
	iny
	bne _skip
	lda custom_palette_fade_speed
	bne _skip
	lda $05cf
	bne _skip
	ldx custom_exit_to
	bpl _exit_to
_exit
	lda #NMI_HANDLER_EXIT_CUSTOM
	sta nmi_handler_id
_skip
	rts

_exit_to
	stx custom_id
	lda #NMI_HANDLER_INIT_CUSTOM
	sta nmi_handler_id
	rts





clear_nametables
	lda #$20
	sta $2006
	lda #0
	tax
	sta $2006
-	.rept 8
		sta $2007
	.next
	inx
	bne -
	rts


clear_oam
	ldx #$1c
	lda #$f7
-	.for i=0,i<$100,i=i+$20
		sta $0400+i,x
	.next
	.rept 4
		dex
	.next
	bpl -
	rts
	



set_default_chr_banks
	ldx #4
	stx $e000
	inx
	stx $e002
	inx
	stx $e001
	inx
	stx $e003
	inx
	stx $d000
	inx
	stx $d002
	rts




setup_cursor_sprite
	sta $0400
	sta $0404
	clc
	adc #8
	sta $0408
	sta $040c

	tya
	sta $0403
	sta $040b
	clc
	adc #8
	sta $0407
	sta $040f

	lda #$d0
	sta $0401
	lda #$c9
	sta $0405
	lda #$f0
	sta $0409
	lda #$e9
	sta $040d

	lda #3
	sta $0402
	sta $0406
	sta $040a
	sta $040e

	rts
	
	
	
	
	
custom_sin_tbl	.byte 128 + 127.5 * sin(range(256) * pi / 128)
	
	
	.align $10
	.enc "ascii"
	.text "If you are reading this, send me an email!  ---> karmic.c64 at gmail <---  2026.04.19"
	.endsection
	
