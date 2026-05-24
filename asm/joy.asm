	
	.section prg_f_joy

	txa
	pha
	tya
	pha
	jsr readjoy
-	ldx $0b
	ldy $0d
	jsr readjoy
	cpx $0b
	bne -
	cpy $0d
	bne -
	pla
	tay
	pla
	tax
	lda $0c
	eor #$ff
	and $0b
	sta $09
	lda $0e
	eor #$ff
	and $0d
	sta $0a
	ora $09
	rts
	.endsection
	
	
	
	
	
	.section prg_f
	
	
readjoy
	lda #1
	sta $4016
	lsr
	sta $4016
	ror
	sta $0d
	
-	lda $4016
	and #3
	cmp #1
	ror $0b
	lda $4017
	and #3
	cmp #1
	ror $0d
	bcc -
	
	rts
	
	
	.endsection