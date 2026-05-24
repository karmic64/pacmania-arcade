
	.enc "8x8-font"

ERROR_REGION_LOCK = 0
ERROR_SRAM = 1


	.virtual custom_zp_end
error_id	.byte ?
	.endv

	#add_custom ERROR, error

	.section prg_6

error	.block

	lda #$3f
	sta $2006
	lda #$00
	sta $2006
	ldx #8
-	lda #$0f
	sta $2007
	lda #$1c
	sta $2007
	lda #$28
	sta $2007
	lda #$20
	sta $2007
	dex
	bne -

	jsr set_default_chr_banks

	jsr clear_nametables

	ldx error_id

	lda #$21
	sta $2006
	lda #$20
	sec
	sbc _text_length_tbl,x
	lsr
	ora #$e0
	sta $2006
	ldy _text_index_tbl,x
	lda _text_length_tbl,x
	tax
-	lda _text_base,y
	sta $2007
	iny
	dex
	bne -



	lda #NMI_HANDLER_NORMAL
	sta nmi_handler_id

	lda #$0a
	sta $05

	jmp nmi._exit


_ERROR_TEXTS=[_region_lock_text,_sram_text]

_text_index_tbl	.byte _ERROR_TEXTS-_text_base
_text_length_tbl	.byte size(_ERROR_TEXTS)

_text_base
_region_lock_text	.text "SORRY, NTSC ONLY!"
_sram_text	.text "SRAM ERROR"


	.bend

	.endsection


