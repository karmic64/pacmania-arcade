	
	.enc "8x8-font"
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; patches
	
	* = prg_addr(4, $8e6b)
	jsr init_title_screen
	
	* = prg_addr(4, $8e89)
	inc $3f
	nop
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; extra code
	
	#add_nmi_handler TITLE, title_nmi_handler
	
	* = prg_addr(4, $8f38)
	.logical $8f38
init_title_screen
	lda #NMI_HANDLER_TITLE
	sta nmi_handler_id
	jmp $ebcf
	
	
title_nmi_handler
	lda #$6d
	ldx #<_split_irq
	ldy #>_split_irq
	jsr set_irq
	
	lda #4
	sta $2000
	
	ldx #$01
	ldy #$22
	jsr title_write_both_filmstrip
	
	ldx #$1d
	jsr title_write_both_filmstrip
	
	ldx #$14
	stx $d000
	inx
	stx $d002
	inx
	stx $d001
	inx
	stx $d003
	
	jmp nmi._repair_ppuctrl
	
	
_split_irq
	pha
	txa
	pha
	
	ldx #15
-	dex
	bne -
	
	ldx #8
	stx $d000
	inx
	stx $d002
	sta $f001
	pla
	tax
	pla
	rti
	
	
	
	
	
	.cerror * > $8f86, "too long"
	.here
	
	
	
	
	.section prg_4
	
title_write_both_filmstrip
	lda $3f
	and #7
	jsr title_write_filmstrip
	
	inx
	and #7
	ora #8
	
title_write_filmstrip
	sty $2006
	stx $2006
	
	ora #$40
	.for i = 0, i < 6, i=i+1
		sta $2007
		eor #$10
		sta $2007
		.if i < 5
			eor #$10
		.endif
	.next
	rts
	
	
	.endsection
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; options selector
	
	
	;;;;;;; screen init
	
	* = prg_addr(5, $b1e4)
	.logical $b1e4
	
	.byte 0 ;terminate the nametable data early (after the logo)
	
init_title_nametable
	jsr $e7d3
	
	;; selector background
	lda #$22
	sta $2006
	lda #$03
	sta $2006
	
	lda #0
	ldx #12
	bne +
_bg_loop
	eor #$20
	ldy #6
-	sta $2007
	dey
	bne -
	eor #$20
+	ldy #26
-	sta $2007
	dey
	bne -
	dex
	bne _bg_loop
	
	
	;; selector nt
	
	ldy #0
_selector_nt_loop
	lda title_screen_selector_nt_data,y
	beq _selector_nt_done
	sta $2006
	iny
	lda title_screen_selector_nt_data,y
	sta $2006
	iny
	ldx title_screen_selector_nt_data,y
-	iny
	lda title_screen_selector_nt_data,y
	sta $2007
	dex
	bne -
	iny
	gne _selector_nt_loop
	
_selector_nt_done
	
	;; attributes
	lda #$23
	sta $2006
	lda #$c0
	sta $2006
	
	ldx #$3f
-	lda _attributes,x
	sta $2007
	dex
	bpl -
	
	rts
	
	
	
_attributes	.text x"15450500000000005559AA2A0000000004010000000000000000000000000000CCFFFFFFFFFFFFFFCCFFFFFFFFFFFFFFCCFFFFFFFFFFFFFF0000000000000000"[::-1]
	
	
	.cerror * > $b2e2, "too long"
	.here
	
	
	.section prg_4
	
title_screen_selector_nt_data
	;; "one player"
	.byte $22,$2b, 10, $6b,$6c,$68,$00,$6e,$69,$6f,$70,$68,$71
	.byte $22,$4b, 10, $72,$75,$73,$00,$77,$73,$75,$74,$73,$75
	
	;; "two players"
	.byte $22,$6b, 11, $6a,$6d,$6b,$00,$6e,$69,$6f,$70,$68,$71,$67
	.byte $22,$8b, 11, $74,$76,$72,$00,$77,$73,$75,$74,$73,$75,$72
	
	;; "options"
	.byte $22,$ab, 7, $6b,$6e,$6a,$6a,$6b,$6c,$67
	.byte $22,$cb, 7, $72,$77,$74,$78,$72,$75,$72
	
	;; "namco"
	.byte $23,$0d, 7, $3c,$3d,$3e,$3f,$64,$65,$66
	;; copyright
	.byte $23,$45, 22
	.text $3b," 1980 1987 NAMCO LTD."
	
	.byte 0
	
	.endsection
	
	
	
	* = prg_addr(4, $8eaa)
	jsr init_title_nametable
	
	
	
	
	
	;;;;;;;; cursor move and selection
	
	* = prg_addr(4, $8edb)
	.logical $8edb
	
title_handle_cursor
	jsr $eb53
	lda $09
	and #$0b
	bne _exit_done
	
	lda $09
	and #$34
	beq _exit_not_done
	
	ldx $71
	
	and #$24
	bne _down
	
_up
	dex
	bpl _set_oam_y
	ldx #2
	gne _set_oam_y
	
_down
	inx
	cpx #3
	bcc _set_oam_y
	ldx #0
	
_set_oam_y
	stx $71
	txa
	asl
	asl
	asl
	asl
	adc #$84
	sta $0400
	sta $0404
	adc #8
	sta $0408
	sta $040c
	
	lda #$0b
	jsr $df57
	
_exit_not_done
	clc
	rts
	
_exit_done
	sec
	rts
	
	.cerror * > $8f38, "too long"
	.here
	
	
	* = prg_addr(4, $8ecb)
	.byte $84
	* = prg_addr(4, $8ecb+4)
	.byte $84
	* = prg_addr(4, $8ecb+8)
	.byte $8c
	* = prg_addr(4, $8ecb+$c)
	.byte $8c
	
	
	
	
	
	* = prg_addr(4, $844c)
	jmp demo_start_hook
	
	* = prg_addr(FIXED_BANK-1, $def1)
	jmp after_title_screen
	
	.section prg_4
demo_start_hook
	lda #0
	sta $71
	jmp $eba5
	
	.endsection
	
	
	.section prg_4
	
after_title_screen
	lda $71
	cmp #2
	bcs +
	jmp $e0b3
+	jsr $8a53
	ldx #CUSTOM_OPTIONS
	jsr enter_custom
	jmp new_reset
	
	.endsection
	
	
	
	
	
	
	
