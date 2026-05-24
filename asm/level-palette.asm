
	.section prg_4

get_current_round_palette
	ldx $e1
get_round_palette
	lda settings.region
	bne _jp
	lda $c01f,x
	tax
	rts

_jp
	lda _jp_tbl,x
	tax
	rts

_jp_tbl
	.byte $13,$00
	.byte $04,$04,$15
	.byte $06,$06,$17
	.byte $08,$08,$19

	.byte $13,$00,$14
	.byte $04,$15,$16
	.byte $06,$17,$18
	.byte $08,$19,$1a

	.endsection


	* = prg_addr(4, $8a3c)	;initial load
	jsr get_round_palette
	* = prg_addr(FIXED_BANK-1, $d7ac)	;after die
	jsr get_round_palette
	* = prg_addr(FIXED_BANK, $e3ab)	;after level complete flash
	jsr get_round_palette


	
	* = prg_addr(FIXED_BANK,$e389) ;level complete flash
	.logical $e389
level_complete_flash
	lda $72
	lsr
	bcc _gray
_normal
	jsr get_current_round_palette
	gpl _flash
_gray
	ldy $03
	ldx $d95a,y
_flash
	ldy #0
	jsr $e842
	.fill $e3a2-*,$ea
	.here
	