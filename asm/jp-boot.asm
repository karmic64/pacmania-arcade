	.enc "8x8-font"

	#add_custom JP_BOOT, jp_boot.main
	#add_nmi_handler JP_BOOT, jp_boot.nmi_handler



	.section prg_6

jp_boot	.block

	.virtual custom_zp_end
timer	.word ?
	.endv

main

	ldx #$0f
	stx custom_palette._bg
	stx custom_palette._bg_0+0
	stx custom_palette._bg_0+2
	inx
	stx custom_palette._bg_0+1
	jsr write_custom_palette

	jsr set_default_chr_banks

	jsr clear_nametables

	lda #$64
	sta custom_temp+0
	lda #$20
	sta custom_temp+1

	ldy #0
_line_loop
	lda custom_temp+1
	sta $2006
	lda custom_temp+0
	sta $2006

	lda text,y
	bmi _text_done
-	sta $2007
	iny
	lda text,y
	bpl -
	iny

	lda custom_temp+0
	clc
	adc #$40
	sta custom_temp+0
	bcc _line_loop
	inc custom_temp+1
	gcs _line_loop

_text_done

	lda #$20
	sta timer
	lda #3
	sta timer+1

	lda #NMI_HANDLER_JP_BOOT
	sta nmi_handler_id

	jmp nmi._exit



nmi_handler
	lda timer+1
	cmp #3
	bcs _disable
	cmp #1
	bne _enable
	lda timer
	beq _enable
	cmp #$40
	bcc _disable

_enable
	lda #$0a
	gne +
_disable
	lda #0
+	sta $05


	jsr nmi_handle_custom

	dec timer
	bne +
	dec timer+1
	bne +

	lda #NMI_HANDLER_EXIT_CUSTOM
	sta nmi_handler_id

+	jmp nmi._exit


text
	.text "        NOTICE",$ff
	.text " THIS GAME IS FOR USE",$ff
	.text "EXCLUSIVELY IN JAPAN.",$ff
	.text " THE SALE, EXPORT, USE",$ff
	.text "OR OPERATION OF THIS",$ff
	.text "GAME OUTSIDE OF JAPAN",$ff
	.text "MAY BE A VIOLATION OF",$ff
	.text "INTERNATIONAL COPYRIGHT,",$ff
	.text "TRADEMARK AND/OR OTHER",$ff
	.text "RELATED LAWS SUBJECTING",$ff
	.text "THE VIOLATOR TO LEGAL",$ff
	.text "PENALTIES.",$ff
	.byte $ff


	.bend

	.endsection

