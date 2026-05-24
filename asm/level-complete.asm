

	* = prg_addr(FIXED_BANK,$e2f6)
	jsr init_applause_sample




	.enc "level-complete"
	.cdef "AZ",$00
	.cdef "!!",$1a
	.cdef "''",$1b
	.cdef "  ",$20
	.cdef "09",$21


	.section prg_5

get_level_complete_message
	lda settings.region
	bne _jp
	lda $e356,x
	rts

_jp
	lda #$21
	sta $2006
	lda #$00
	sta $2006
	ldy #$60
	lda #' '
-	sta $2007
	dey
	bne -

	lda #$21
	sta $2006
	lda #$20 + (32-size(_jp_clear_text))/2
	sta $2006
	ldy #size(_jp_clear_text)-1
-	lda _jp_clear_text,y
	sta $2007
	dey
	bpl -

	lda #$23
	sta $2006
	lda #$d5
	sta $2006
	lda #$fa
	sta $2007

	lda _jp_tbl,x
	rts

_jp_tbl
	.byte $00,$01
	.byte $00,$00,$01
	.byte $00,$00,$01
	.byte $00,$00,$06

	.byte $00,$00,$01
	.byte $00,$00,$01
	.byte $00,$00,$01
	.byte $00,$00,$06

_jp_clear_text	.text "NICE  CLEARANCE!"[::-1]

	.endsection

	* = prg_addr(FIXED_BANK, $e31d)
	jsr get_level_complete_message

