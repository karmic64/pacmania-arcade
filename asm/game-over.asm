
	.section prg_5

clear_all_oam
	jsr $9cbc
clear_upper_oam
	ldx #$38
	lda #$f7
-	sta $0400,x
	inx
	inx
	inx
	inx
	bne -
	rts


	.endsection

	* = prg_addr(FIXED_BANK, $e50c)
	jsr clear_all_oam
	* = prg_addr(FIXED_BANK, $e566)
	jsr clear_all_oam




	;;;;;; continue credits count

	* = prg_addr(FIXED_BANK, $e52d)
	jsr setup_continue_credits


	.section prg_5

setup_continue_credits
	jsr $9bd4
	jsr clear_upper_oam

	lda #$88
	sta $90

	ldx #$40
	ldy #size(_credit_text)-1
-	lda #$b0
	sta $0400,x
	lda _credit_text,y
	sta $0401,x
	lda #3
	sta $0402,x
	lda $90
	sta $0403,x
	sec
	sbc #8
	sta $90
	inx
	inx
	inx
	inx
	dey
	bpl -

	lda #$b0
	sta $0400,x
	lda $df
	clc
	adc #$21
	sta $0401,x
	lda #$03
	sta $0402,x
	lda #$98
	sta $0403,x

	rts



_credit_text	.byte $02,$11,$04,$03,$08,$13



	.endsection





	;;;;;; game over "see you!"

	* = prg_addr(FIXED_BANK, $e504)
	jsr setup_see_you

	; change "game over" position/spacing
	* = prg_addr(4, $9c75)
	.byte $10


	.section prg_5

setup_see_you
	jsr $9bd4
	jsr clear_upper_oam

	lda #$68 + (size(_text)-1)*8
	sta $90

	ldx #$40
	ldy #size(_text)-1
-	lda #$84
	sta $0400,x
	lda _text,y
	sta $0401,x
	lda #3
	sta $0402,x
	lda $90
	sta $0403,x
	sec
	sbc #8
	sta $90
	inx
	inx
	inx
	inx
	dey
	bpl -

	;grayscale
	ldy 3
	ldx $d95a,y
	ldy #0
	jsr $e842

	ldy #$0f
-	lda ($0f),y
	sta $0700,y
	dey
	bpl -
	rts

_text	.byte $12,$04,$04,$20,$18,$0e,$14,$1a

	.endsection




