	
	.enc "ascii"

	.section ram_nvram
nvram_signature	.fill 4
	.endsection


	.section ram_stack
;tv_type	.byte ?
	.endsection

TV_TYPE_NTSC = $0b
TV_TYPE_PAL = $0c
TV_TYPE_DENDY = $0d
	
	
	
	.section prg_f
	
new_reset
	sei
	cld
	ldx #$ff
	txs
	inx
	txa
	sta $2000
	sta $2001
	
	ldy #$a0
	sty $b003
	sta $9000
	sta $a000
	sta $b000
	ldy #$fe
	sty $c000
	
	ldy #3
	sty $8000
	jmp reset2

	
	.endsection



	.section prg_6

reset2
	lda #0
	tax
-	sta $0000,x
	sta $0100,x
	sta $0200,x
	sta $0300,x
	sta $0400,x
	sta $0600,x
	sta $0700,x
	.for i=0, i<size(ram_sram), i=i+$100
		sta ram_sram+i,x
	.next
	inx
	bne -
	ldx #$4b
-	sta $0500,x
	inx
	bne -

	dec nmi_in_nmi_flag

	sta $4010
	stx $f001

	lda #3
	jsr set_prg_bank._set

	ldx #size(new_irq_src)-1
-	lda new_irq_src,x
	sta new_irq,x
	dex
	bpl -

	jsr mus_reset

	cli

	;; check nvram

	ldx #size(nvram_signature)-1
-	lda _signature,x
	cmp nvram_signature,x
	bne _nvram_reset
	dex
	bpl -
	gmi _nvram_ok

_nvram_reset
	lda #0
	tax
-	.for i=0, i<size(ram_nvram), i=i+$100
		sta ram_nvram+i,x
	.next
	inx
	bne -

	ldx #size(nvram_highscores)-1
-	lda $ce68,x
	sta nvram_highscores,x
	dex
	bpl -

	ldx #size(settings)-1
-	lda default_settings,x
	sta nvram_settings,x
	dex
	bpl -

	ldx #size(nvram_signature)-1
-	lda _signature,x
	sta nvram_signature,x
	dex
	bpl -

_nvram_ok
	ldx #size(nvram_highscores)-1
-	lda nvram_highscores,x
	sta $0505,x
	dex
	bpl -

	ldx #size(settings)-1
-	lda nvram_settings,x
	sta settings,x
	dex
	bpl -

	;; wait for ppu ready

	lda $2002
-	lda $2002
	bpl -
-	lda $2002
	bpl -

	lda #NMI_HANDLER_COUNT
	sta nmi_handler_id
	lda #$88
	sta $04
	sta $2000

	;; check sram

	ldy #0
	sty custom_temp+0
	lda #$60
	sta custom_temp+1
	lda #(>sram_end) - $60
	sta custom_temp+2
-	lda (custom_temp+0),y
	tax
	sta (custom_temp+0),y
	cmp (custom_temp+0),y
	bne _sram_bad
	eor #$ff
	sta (custom_temp+0),y
	cmp (custom_temp+0),y
	bne _sram_bad
	txa
	sta (custom_temp+0),y
	iny
	bne -
	inc custom_temp+1
	dec custom_temp+2
	bne -

	;; get tv type

	ldx #0
	ldy #0
	jsr $eba5

	lda $72
-	cmp $72
	bne +
	inx
	bne -
	iny
	bne -
+	;sty tv_type
	cpy #TV_TYPE_PAL
	beq _is_pal

	;; done !

	lda settings.region
	beq _no_jp_boot

	lda #$9e
	cmp $0500
	bne _do_jp_boot
	cmp $0501
	beq _no_jp_boot

_do_jp_boot
	ldx #CUSTOM_JP_BOOT
	jsr enter_custom_sub
_no_jp_boot

_start
	lda #$9e
	sta $0500
	sta $0501

	lda #NMI_HANDLER_NORMAL
	sta nmi_handler_id
	lda #0
	sta $04
	sta $2000

	jmp $deeb


_sram_bad
	txa
	sta (custom_temp+0),y
	lda #ERROR_SRAM
	jmp _is_error

_is_pal
	lda #ERROR_REGION_LOCK

_is_error
	sta error_id
	inc mus_paused
	ldx #CUSTOM_ERROR
	jmp enter_custom_sub


_signature	.dword DATE_NANOSECONDS


	.endsection

	
	
	
	
	* = prg_addr(FIXED_BANK,$fffc)
	.word new_reset
	
	
