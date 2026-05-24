

	* = prg_addr(4,$92d4)
	lda #11	;jungly_intro when before jungly steps
	* = prg_addr(4,$98c9)
	lda #12	;hiscore on high score table
	* = prg_addr(4,$94a7)
	lda #13	;allclear when after jungly steps



	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; region stuff


	.section prg_4

get_round_cutscene
	lda settings.region
	bne _jp
	lda $8fed,x
	rts

_jp
	lda _jp_tbl,x
	rts

_jp_tbl
	.byte $00,$ff
	.byte $01,$ff,$ff
	.byte $02,$ff,$ff
	.byte $03,$ff,$ff

	.byte $04,$ff,$ff
	.byte $ff,$ff,$ff
	.byte $ff,$ff,$ff
	.byte $ff,$ff,$ff

	.endsection


	* = prg_addr(4, $8f9f)
	jsr get_round_cutscene



	.enc "cutscene"
	.cdef "AZ",$00
	.cdef "..",$1a
	.cdef "''",$1b
	.cdef "!!",$1c
	.cdef ",,",$1d
	.cdef "::",$1f
	.cdef "  ",$21

	.section prg_4

write_jp_cutscene_text
	lda #$20
	sta $2006
	ldx #$00
	stx $2006
	lda #' '
-	sta $2007
	inx
	bne -

	ldx $00
	cpx #2
	bne +
	lda #$23
	sta $2006
	lda #$c0
	sta $2006
	ldy #8
	lda #$f0
-	sta $2007
	dey
	bne -
+

	lda jp_cutscene_text._tbl_lo,x
	sta $0f
	lda jp_cutscene_text._tbl_hi,x
	sta $10

_loop
	ldy #0
	lda ($0f),y
	beq _done
	ldx #$20
	stx $2006
	;iny
	;lda ($0f),y
	sta $2006
-	iny
	lda ($0f),y
	bmi _block_done
	sta $2007
	gpl -

_block_done
	tya
	sec
	adc $0f
	sta $0f
	bcc _loop
	inc $10
	gcs _loop

_done
	rts


	.endsection

	.section prg_5

jp_cutscene_text

_TBL = [jp_cutscene_text._block,jp_cutscene_text._park,jp_cutscene_text._sand,jp_cutscene_text._jung,jp_cutscene_text._over]
_tbl_lo	.byte <_TBL
_tbl_hi	.byte >_TBL

_centered_line	.macro
	;.byte >(\1)
	.byte <(\1) + (32 - len(\2))/2
	.text \2
	.byte $ff
	.endm

_block
	#_centered_line $2040, "WELCOME TO THE PACMAN WORLD."
	#_centered_line $2080, "LET'S HAVE FUN WITH PACMAN."
	#_centered_line $20c0, "NOW, LET'S GO TO BLOCK TOWN."
	.byte $00

_park
	#_centered_line $2040, "WELCOME TO PACMAN'S PARK."
	#_centered_line $2080, "NOW, LADIES AND GENTLEMEN!"
	#_centered_line $20c0, "THIS IS THE PACMAN THEATER."
	.byte $00

_sand
	#_centered_line $2040, "COMMONS ARE PLAYING OUTSIDE."
	#_centered_line $2080, "BE CAREFUL!"
	#_centered_line $20c0, "WARE THE JUMPING MONSTERS."
	.byte $00

_jung
	#_centered_line $2040, "NEXT WE GO TO JUNGLY STEPS."
	#_centered_line $2080, "YOU BETTER WATCH OUT OR..."
	#_centered_line $20c0, "ANYWAY, THE SHOW MUST GO ON!"
	.byte $00

_over
	#_centered_line $2020, "NICE GOING!"
	#_centered_line $2040, "YOU OUTLIVED THE FOUR WORLD."
	#_centered_line $2060, "TOO BAD YOU'RE NOT OVER."
	#_centered_line $2080, "AS YOU KNOW,"
	#_centered_line $20c0, "THE SHOW'S GONNA GO ON!"
	.byte $00

	.endsection














	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; cutscene filmstrip

	;; filmstrip chr for cutscenes
	* = CHR_ROM_BASE + $6800
  #patch_filmstrip_chr



	* = prg_addr(4, $95f2)
	.logical $95f2
	inc $cf
set_cutscene_filmstrip_handler
	lda #NMI_HANDLER_CUTSCENE_FILMSTRIP
	sta nmi_handler_id
	rts
	.here

	* = prg_addr(4, $8fb1)
	jsr init_write_cutscene_filmstrip


	.section prg_4
nmi_cutscene_filmstrip

	jsr write_cutscene_filmstrip

	lda #NMI_HANDLER_NORMAL
	sta nmi_handler_id

	jmp nmi._repair_ppuctrl


init_write_cutscene_filmstrip
	jsr $e7d3

	lda settings.region
	beq +
	jsr write_jp_cutscene_text
+
	jsr write_cutscene_filmstrip
	lda $00
	cmp #2
	bne +
	jsr write_jungly_steps_cutscene_tiles
+	lda $04
	sta $2000
  rts


write_cutscene_filmstrip
	lda #4
	sta $2000

	ldx #$02
	ldy #$21
	jsr _write_both

	ldx #$1c

_write_both
	lda $cf
	and #7
	jsr _write_one

	inx
	and #7
	ora #8

_write_one
	sty $2006
	stx $2006

	ora #$80
	.for i = 0, i < 9, i=i+1
		sta $2007
		eor #$10
		sta $2007
		.if i < 8
			eor #$10
		.endif
	.next
	rts
	.endsection

	#add_nmi_handler CUTSCENE_FILMSTRIP, nmi_cutscene_filmstrip




	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; jungly steps cutscene

	;; spinning tiles chr

	* = CHR_ROM_BASE + $6400
	.binary "../Pac-Mania (Tengen) [!].nes",$16230,$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16230+(9*$10),$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16430,$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16430+(9*$10),$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16630,$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16630+(9*$10),$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16830,$8*$10
	.binary "../Pac-Mania (Tengen) [!].nes",$16830+(9*$10),$8*$10


	* = prg_addr(4,$91fc)
	jsr jungly_steps_cutscene_tiles_check

	* = prg_addr(4,$9207)
	.logical $9207
	lda $05cf  ;check for music end instead of when the ghosts go off-screen
	bne $91f9
	rts
	.here



	.section prg_5
jungly_steps_cutscene_tiles_check
  lda $cf
  and #3
  bne +
  lda #NMI_HANDLER_JUNGLY_STEPS_CUTSCENE
  sta nmi_handler_id
+ rts



nmi_jungly_steps_cutscene
  jsr write_cutscene_filmstrip
  jsr write_jungly_steps_cutscene_tiles

	lda #NMI_HANDLER_NORMAL
	sta nmi_handler_id

	jmp nmi._repair_ppuctrl



write_jungly_steps_cutscene_tiles
  lda #0
  sta $2000

  ldx #$24
  ldy #$21
  jsr _write_both

  ldx #$e4
  ldy #$22

_write_both
  lda $cf
  lsr
  lsr
  and #7
  pha
  jsr _write_one
  txa
  clc
  adc #$20
  tax
  bcc +
  iny
+ pla
  ora #8

_write_one
  sty $2006
  stx $2006

  ora #$40
  .for i=0,i<6,i=i+1
    sta $2007
    eor #$10
    sta $2007
    eor #$30
    sta $2007
    eor #$10
    sta $2007
    .if i < 5
      eor #$30
    .endif
  .next
  rts


	.endsection

	#add_nmi_handler JUNGLY_STEPS_CUTSCENE, nmi_jungly_steps_cutscene








