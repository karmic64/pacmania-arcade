  * = prg_addr(4, $89cd)
  ldx #CUSTOM_ENDING
  jmp enter_custom


  * = prg_addr(FIXED_BANK-1,$deee)
  ;jsr $89cd


  ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


	.include "../out/ending-pacman.inc"

  ;; pacman chr
  * = CHR_ROM_BASE + $6220
  .binary "../out/ending-pacman.chr",$10,($40-$22)*$10
  * = CHR_ROM_BASE + $6a30
	.binary "../out/ending-pacman.chr",($40-$22)*$10+$10,($ae-$a3)*$10
  * = CHR_ROM_BASE + $6b10
	.binary "../out/ending-pacman.chr",(($40-$22)+($ae-$a3))*$10+$10,($c0-$b1)*$10
  * = CHR_ROM_BASE + $6c30
	.binary "../out/ending-pacman.chr",(($40-$22)+($ae-$a3)+($c0-$b1))*$10+$10,($ca-$c3)*$10
  * = CHR_ROM_BASE + $6d20
	.binary "../out/ending-pacman.chr",(($40-$22)+($ae-$a3)+($c0-$b1)+($ca-$c3))*$10+$10,($d4-$d2)*$10





  .section prg_6

ending  .block


TEXT_AREA_WIDTH = 20
TEXT_AREA_HEIGHT = 18


	.virtual custom_zp_end
filmstrip_level	.byte ?

credits_text_ptr	.word ?
credits_text_mode	.byte ?
credits_text_row	.byte ?
credits_y_scroll_frac	.byte ?
credits_y_scroll	.byte ?
credits_text_buf	.fill TEXT_AREA_WIDTH

credits_write_line_flag	.byte ?
credits_write_attribs_flag	.byte ?
credits_y_scroll_irq	.byte ?

pacman_map_ptr	.word ?


	.cerror * > CUSTOM_ZP_MAX, "too long"
	.endv


	.virtual $054b
credits_attribs	.fill $40
	.endv


	.enc "ascii"

ending_main

  ldx #8
  stx $d000
  ldx #$18
  stx $d002
  ldx #$1a
  stx $d001
  inx
  stx $d003

  lda #$20
  sta $2006
  ldy #$4
  lda #0
  tax
  sta $2006
- sta $2007
  inx
  bne -
  dey
  bne -

  ldy #30
-	lda #0
	sta $2007
	sta $2007

	ldx #$1c
	lda #$20
-	sta $2007
	dex
	bne -

	lda #0
	sta $2007
	sta $2007
	dey
	bne --

  ;;

  ldy #0
_init_text_loop
  lda ending_text,y
  bmi _init_text_done
  sta $2006
  iny
  lda ending_text,y
  sta $2006
  iny
- lda ending_text,y
  iny
  cmp #$ff
  beq _init_text_loop
  sta $2007
  gne -

_init_text_done

	lda #$23
	sta $2006
	lda #$c0
	sta $2006

	ldx #8
	lda #$f0
-	sta $2007
	dex
	bne -


	;;;;;;

	ldx #7
-	lda credits_attrib_tbl,x
	.for i=0,i<8,i=i+1
		sta credits_attribs+(i*8),x
	.next
	dex
	bpl -

	lda #$27
	sta $2006
	lda #$c0
	sta $2006
-	inx
	lda credits_attribs,x
	sta $2007
	cpx #$3f
	bcc -



	;;;;;;;

	lda #<ending_palette
	ldx #>ending_palette
	jsr init_custom_palette_fade_in

	lda #0
	sta filmstrip_level
	sta credits_text_row
	sta credits_y_scroll_frac
	sta credits_y_scroll
	sta credits_write_attribs_flag
	lda #'['
	sta credits_text_mode
	lda #$ff
	sta credits_write_line_flag

	lda #<credits_text
	sta credits_text_ptr
	lda #>credits_text
	sta credits_text_ptr+1

	lda #5
	sta custom_music_init_flag

	lda #NMI_HANDLER_ENDING
	sta nmi_handler_id

	lda #$0a
	sta $05



	jmp nmi._exit



  ;;;;;;;;;;;;;;;;;;;;;;;;;

ending_nmi
	lda #$a4
	ldx #<ending_irq_1
	ldy #>ending_irq_1
	jsr set_irq

	lda credits_y_scroll
	sta credits_y_scroll_irq

	jsr write_filmstrip
	lda #0
	sta $2000

	jsr write_credits_text_line
	jsr write_credits_attribs

  jsr nmi_handle_custom

	jsr custom_palette_fade
	jsr exit_custom_on_fadeout_done


	inc filmstrip_level

	jsr handle_credits_text


	lda custom_palette_fade_speed
	bne +
	lda $05cf
	bne +
	lda #$0c
	sta custom_palette_fade_speed
+


  jmp nmi._exit




ending_irq_1
	pha
	txa
	pha
	tya
	pha

	lda #$100 - (TEXT_AREA_HEIGHT * 8)
	ldx #<ending_irq_2
	ldy #>ending_irq_2
	jsr set_irq

	php
	plp

	lda #$04
	sta $2006
	lda credits_y_scroll_irq
	sta $2005
	ldx #0
	and #$f8
	asl
	asl
	stx $2005
	sta $2006

	pla
	tay
	pla
	tax
	pla
	rti


ending_irq_2
	pha
	sta $f001

	php
	plp

	lda #0
	sta $2006
	lda #$40
	sta $2005
	lda #0
	sta $2005
	sta $2006

	pla
	rti







write_filmstrip
	lda #4
	sta $2000

	ldx #$02
	ldy #$24
	jsr _both

	ldx #$1c

_both

	lda credits_y_scroll
	lsr
	clc
	adc filmstrip_level
	and #7
	jsr _one

	inx
	and #7
	ora #8

_one
	sty $2006
	stx $2006

  ora #$80
	.for i = 0, i < 15, i=i+1
		sta $2007
		eor #$10
		sta $2007
		.if i < 14
			eor #$10
		.endif
	.next
  rts




write_credits_text_line
	ldy credits_write_line_flag
	bmi _no
	lda credits_text_line_dest_tbl_hi,y
	sta $2006
	lda credits_text_line_dest_tbl_lo,y
	sta $2006

	.for i=0, i<TEXT_AREA_WIDTH, i=i+1
		lda credits_text_buf+i
		sta $2007
	.next

	lda #$ff
	sta credits_write_line_flag
_no
	rts


write_credits_attribs
	lda credits_write_attribs_flag
	bpl +
	ldx #$27
	stx $2006
	sta $2006
	and #$38
	sta credits_write_attribs_flag
	tax
	.for i=0,i<8,i=i+1
		lda credits_attribs+i,x
		sta $2007
	.next
+	rts




handle_credits_text
	lda credits_text_mode
	beq _no_scroll

	ldx credits_y_scroll
	lda credits_y_scroll_frac
	clc
	adc #$c0
	sta credits_y_scroll_frac
	bcc ++
	inx
	cpx #$f0
	bcc +
	ldx #0
+	stx credits_y_scroll
+
	txa
	clc
	adc #(TEXT_AREA_HEIGHT*8)-1
	bcs _scroll_overflow
	cmp #$f0
	bcc _no_scroll_overflow
_scroll_overflow
	sbc #$f0
_no_scroll_overflow
	lsr
	lsr
	lsr
	cmp credits_text_row
	beq _no_scroll

	sta credits_text_row
	sta credits_write_line_flag

	ldx #TEXT_AREA_WIDTH-1
	lda #$20
-	sta credits_text_buf,x
	dex
	bpl -

_go_to_mode
	lda credits_text_mode
	ldy #0
	cmp #'['
	beq _left_justify
	cmp #']'
	beq _right_justify
	cmp #'_'
	beq _center_justify
	cmp #'^'
	beq _pacman_image

_no_scroll
	rts


_pacman_image
	lda pacman_map_ptr
	cmp #<pacman_map_end
	lda pacman_map_ptr+1
	sbc #>pacman_map_end
	bcs _pacman_image_over

	ldy #ENDING_PACMAN_WIDTH-1
-	lda (pacman_map_ptr),y
	sta credits_text_buf + (TEXT_AREA_WIDTH - ENDING_PACMAN_WIDTH)/2,y
	dey
	bpl -

	lda #ENDING_PACMAN_WIDTH
	clc
	adc pacman_map_ptr
	sta pacman_map_ptr
	bcc +
	inc pacman_map_ptr+1
+
	lda #2
	jmp _do_attribs


_pacman_image_over	;;falling through to here is ok...
_center_justify
	jsr _check_mode
	jsr _get_line_length
	lda #TEXT_AREA_WIDTH
	sec
	sbc custom_temp
	lsr
	tax
	jmp _write_text_to_buf

_right_justify
	jsr _check_mode
	jsr _get_line_length
	lda #TEXT_AREA_WIDTH
	sec
	sbc custom_temp
	tax
	jmp _write_text_to_buf

_left_justify
	jsr _check_mode
	ldx #0
_write_text_to_buf
-	lda (credits_text_ptr),y
	cmp #$0a
	beq _text_done
	sec
	sbc #$20
	sta credits_text_buf,x
	inx
	iny
	gne -
_text_done
	tya
	;sec
	adc credits_text_ptr
	sta credits_text_ptr
	bcc +
	inc credits_text_ptr+1
+

_do_attribs_text
	lda #1
_do_attribs
	sta custom_temp	;palette id

	lda credits_text_row
	lsr
	lsr
	php
	asl
	asl
	asl
	tax
	ora #$c0
	sta credits_write_attribs_flag

	lda custom_temp
	asl
	asl
	ora custom_temp
	plp
	bcc _attribs_top

_attribs_bottom
	asl
	asl
	asl
	asl
	sta custom_temp
	lda credits_attribs+1,x
	and #$0f
	ora custom_temp
_set_attribs
	.for i=1,i<7,i=i+1
		sta credits_attribs+i,x
	.next

	ldy #0
	lda (credits_text_ptr),y
	bne +
	sta credits_text_mode
+	rts

_attribs_top
	sta custom_temp
	lda credits_attribs+1,x
	and #$f0
	ora custom_temp
	jmp _set_attribs


_check_mode
	lda credits_text_row
	lsr
	bcs _cancel_text_scroll

	lda (credits_text_ptr),y
	cmp #'['
	beq _new_mode
	cmp #']'
	beq _new_mode
	cmp #'_'
	beq _new_mode
	cmp #'^'
	beq _new_pacman_image_mode
	rts

_new_pacman_image_mode
	ldx #<pacman_map
	stx pacman_map_ptr
	ldx #>pacman_map
	stx pacman_map_ptr+1

_new_mode
	sta credits_text_mode

	inc credits_text_ptr
	bne +
	inc credits_text_ptr+1
+
	pla
	pla
	jmp _go_to_mode
_cancel_text_scroll
	pla
	pla
	rts


-	iny
_get_line_length
	lda (credits_text_ptr),y
	cmp #$0a
	bne -
	sty custom_temp
	ldy #0
	rts









  .enc "8x8-font"

ending_text
  .text $20,$68, "CONGRATULATIONS!",$ff
  .text $20,$a2, "IT WAS FUN PLAYING WITH YOU.",$ff
  .text $20,$c3, "WE HOPE WE CAN PLAY AGAIN.",$ff
  .text $20,$e2, "BE SEEING YOU...  THANK YOU!",$ff
  .byte $ff

ending_palette
  .byte $0c
  .byte $0f,$28,$20
  .byte $0c,$28,$20	;CREDITS BACKGROUND
  .byte $16,$28,$0f
  .byte $0f,$26,$20
  .byte $20,$16,$25
  .byte $20,$2b,$14
  .byte $20,$02,$21
  .byte $20,$0f,$27



credits_text_line_dest_tbl_lo	.byte <range($2400+((32-TEXT_AREA_WIDTH)/2),$27c0,$20)
credits_text_line_dest_tbl_hi	.byte >range($2400+((32-TEXT_AREA_WIDTH)/2),$27c0,$20)

credits_attrib_tbl
	.byte $00
	.fill 6,$55
	.byte $00

credits_text	.binary "../ending-credits.txt"
	.byte 0


PACMAN_MAP_SRC	:= binary("../out/ending-pacman.map")

pacman_map	.for i=0,i<len(PACMAN_MAP_SRC),i=i+1
		b := PACMAN_MAP_SRC[i]
		b += $60
		b += ((b > $60) ? ($62-$60-1) : 0)
		b += ((b > $7f) ? ($a3-$80) : 0)
		b += ((b > $ad) ? ($b1-$ae) : 0)
		b += ((b > $bf) ? ($c3-$c0) : 0)
		b += ((b > $c9) ? ($d2-$ca) : 0)

		.byte b
	.next
pacman_map_end



  .bend

  .endsection

  #add_custom ENDING, ending.ending_main
  #add_nmi_handler ENDING, ending.ending_nmi

