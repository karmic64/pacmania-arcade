	.enc "ascii"
	.cdef " ~",$20

	.text "NES",$1a
	.byte $02,$00
	
	.include "out/music-constants.asm"
	
	
	.virtual $200
	.dsection ram_sram
	.endv
	
	
	* = $10
	.logical $8000
	
	
	
	
	
	.include "out/music-data.asm"
	.dsection mus_data
	
	
	
	
	
reset
	ldx #$ff
	txs
	
	jsr mus_reset
	
	lda $2002
-	lda $2002
	bpl -
-	lda $2002
	bpl -
	
	lda #0
	tax
	sta $2000
	sta $2001
	sta $2006
	sta $2006
	ldy #$30
-	sta $2007
	inx
	bne -
	dey
	bne -
	
	lda #$3f
	sta $2006
	lda #$00
	sta $2006
	ldx #8
	lda #$0f
	ldy #$30
-	sta $2007
	sty $2007
	sty $2007
	sty $2007
	dex
	bne -
	
	lda #$0f
	sta $2006
	ldx #$00
	stx $2006
-	ldy #8
-	lda font,x
	sta $2007
	inx
	dey
	bne -
	ldy #8
-	lda $2007
	dey
	bne -
	txa
	bpl ---
	
	lda #$ff
	sta 0
	lda #0
	sta 1
	
	lda $2002
	lda #$80
	sta $2000
	
	jmp *
	
	
	
nmi
	lda #$22
	sta $2006
	lda #$cf
	sta $2006
	
	lda 1
	lsr
	lsr
	lsr
	lsr
	ora #$f0
	sta $2007
	
	lda 1
	ora #$f0
	sta $2007
	
	
	
	lda #$00
	sta $2005
	sta $2005
	
	lda #$0a
	sta $2001
	
	
	ldy 0
	jsr readjoy
-	ldx 0
	jsr readjoy
	cpx 0
	bne -
	tya
	eor #$ff
	and 0
	
	bpl +
	pha
	ldx #0
	ldy 1
	jsr mus_init_song
	pla
+	pha
	asl
	bpl +
	jsr mus_reset
+	pla
	
	lsr
	bcc +
	ldx 1
	cpx #MUS_AMT_SONGS-1
	bcs +
	inc 1
+	
	lsr
	bcc +
	ldx 1
	beq +
	dec 1
+	
	
	
	
	
	
	
	ldx #0
	ldy #5
-	dex
	bne -
	dey
	bne -
	
	lda #$0b
	sta $2001
	jsr mus_play
	lda #$0a
	sta $2001
	
	
	
	rti
	
	
	
readjoy
	lda #1
	sta 0
	sta $4016
	lsr
	sta $4016
-	lda $4016
	and #3
	cmp #1
	rol 0
	bcc -
	rts
	
	
	
	
font	.binary "font.chr"
	
	
	
	
	
	
	* = $f000
	.include "out/music-samples.asm"
	
	.include "asm/music-player.asm"
	.dsection mus_code
	
	
	
	
	* = $fffa
	.word nmi,reset,reset
	.here