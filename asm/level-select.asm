

	;;;;;;;;;;;

	.enc "level-select"
	.cdef "AP",$00
	.cdef "RY",$11
	.cdef "02",$19
	.cdef "47",$1c
	.cdef "  ",$23
	.cdef "33",$84
	.cdef "99",$85


	* = CHR_ROM_BASE+$7840
	.byte %00000000 ^ $ff
	.byte %01111110 ^ $ff
	.byte %00001100 ^ $ff
	.byte %00011000 ^ $ff
	.byte %00111100 ^ $ff
	.byte %00000110 ^ $ff
	.byte %11000110 ^ $ff
	.byte %01111100 ^ $ff
	.fill 8,$ff
	.byte %00000000 ^ $ff
	.byte %01111100 ^ $ff
	.byte %11000110 ^ $ff
	.byte %11000110 ^ $ff
	.byte %01111110 ^ $ff
	.byte %00000110 ^ $ff
	.byte %00001100 ^ $ff
	.byte %01111000 ^ $ff
	.fill 8,$ff


	* = prg_addr(4, $972a)
	jsr rewrite_level_select_screen


	* = prg_addr(4,$97d7)
	lda level_select_attrib_base_tbl,x
	* = prg_addr(4,$97f5)
	lda level_select_attrib_base_tbl,x


	* = prg_addr(4,$9778)
	cpx $16


	* = prg_addr(4,$9792)
	jsr get_level_select_v
	* = prg_addr(4,$979f)
	jsr get_level_select_h


	* = prg_addr(4,$975c)
	jsr set_level_select_palette
	* = prg_addr(4,$97d4)
	jsr set_level_select_palette



	* = prg_addr(4,$988a)	;correct palettes used for fadeout
	.byte $0f,$20,$26,$21
	.byte $0f,$20,$21,$1b
	.byte $0f,$20,$22,$0c
	.byte $0f,$33,$23,$13


	.section prg_5
rewrite_level_select_screen
	jsr $e7d3

	ldx settings.region
	lda _max_round_tbl,x
	sta $16

	txa
	beq _not_jp

	;; remove references to courage bonus
	lda #$20
	ldx #$e4
	ldy #$08
	jsr _clear

	lda #$20
	ldx #$f2
	jsr _clear_full

	lda #$22
	ldx #$62
	jsr _clear_full

	lda #$22	;and also jungly steps is no longer unselectable
	ldx #$72
	jsr _clear_full

	;; other text
	ldy #0
_jp_text_next
	lda _jp_text,y
	bmi _jp_text_done
	sta $2006
	iny
	lda _jp_text,y
	sta $2006
	iny
-	lda _jp_text,y
	iny
	cmp #$ff
	beq _jp_text_next
	sta $2007
	gne -
_jp_text_done

_not_jp
	rts


_clear_full
	ldy #12
_clear
	sta $2006
	stx $2006
	lda #' '
-	sta $2007
	dey
	bne -
	rts


_jp_text
	.text $20,$d6, "IDDLE",$ff
	.text $22,$53, "VERY  HARD",$ff
	.text $20,$9b, "3",$ff
	.text $22,$0b, "6",$ff
	.text $22,$1b, "9",$ff
	.byte $ff


_max_round_tbl
	.byte $03,$04



level_select_attrib_base_tbl	.byte $c8,$cc,$e0,$e4	;extended from $97cf


get_level_select_v
	lda settings.region
	bne +
	lda $97cb,x
	rts
+	txa
	eor #2
	rts

get_level_select_h
	lda settings.region
	bne +
	lda $97cc,x
	rts
+	txa
	eor #1
	rts



set_level_select_palette
	cmp #3
	beq +
	jmp $9857
+
	stx 1
	sty 2
	lda #$0c
	sta $11
	lda #$3f
	sta $12
	lda #$04
	jsr $e75e
	jsr $e08c
	ldx #0
-	lda _jungly_pal,x
	sta $0300,y
	iny
	inx
	cpx #4
	bcc -
	jsr $9821
	ldx #3
-	lda _jungly_pal,x
	sta $070c,x
	and #$0f
	sta $072c,x
	dex
	bpl -
	jmp $9885



_jungly_pal
	.byte $0f,$31,$12,$02



	.endsection




	;;;;;;;;;;;;;;;;;


	* = prg_addr(4, $97af)
	lda $e2
	tax
	asl
	jsr get_level_select_round


	.section prg_5
get_level_select_round
	tay
	lda _tbl,y
	sta $e2
	tya
	ora settings.region
	tay
	lda _tbl,y
	rts

_tbl
	.byte $00,$00
	.byte $01,$02
	.byte $03,$05
	.byte $05,$08

	.endsection


