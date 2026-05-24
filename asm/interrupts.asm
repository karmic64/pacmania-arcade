	
	.section ram_stack
frame_count_high	.byte ?

nmi_in_nmi_flag	.byte ?
nmi_handler_id	.byte ?
	.endsection
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; nmi
	
	
	
cur_nmi_handler_id := 0

add_nmi_handler	.segment
NMI_HANDLER_\1	= cur_nmi_handler_id

cur_nmi_handler_id := cur_nmi_handler_id + 1
	
	.section prg_f
	.section nmi_handler_tbl_lo
	.byte <\2
	.endsection
	
	.section nmi_handler_tbl_hi
	.byte >\2
	.endsection
	.endsection
	.endm
	
	
	
	
	.section prg_f_prg_bank_0
	
new_nmi
	bit irq_nmi_flag
	bpl +
	jmp nmi
+	inc irq_nmi_flag
	rti
	
	.endsection
	
	
	
	
	* = prg_addr(FIXED_BANK,$ec10)
	.logical $ec10
nmi_skip
	inc irq_nmi_flag
	rti

nmi_in_nmi
	jsr mus_play_bank
	jmp nmi._exit
	
nmi
	bit irq_nmi_flag
	bpl nmi_skip
	
	pha
_from_irq
	txa
	pha
	tya
	pha

	inc nmi_in_nmi_flag
	bne nmi_in_nmi
	
	ldx nmi_handler_id
	lda nmi_handler_tbl_lo,x
	sta $fe
	lda nmi_handler_tbl_hi,x
	sta $ff
	jmp ($fe)

_repair_ppuctrl = nmi_repair_ppuctrl

_after_handler
	
	bit $8a
	bpl +
	jsr $895a
	jmp ++
+	bit $8b
	bpl +
	jsr $ec82
+	
_oam_dma
	lda #0
	sta $2003
	lda #4
	sta $4014
_set_ppu
	jsr $ebf8
	
_after_ppu
	cli
	jsr mus_play_bank
	jsr $ebe4
	
_count
	inc $72
	bne +
	inc frame_count_high
+	
_exit
	dec nmi_in_nmi_flag
	pla
	tay
	pla
	tax
	pla
	rti

	.cerror * > $ec82, "too long"
	.here
	

	.section prg_f
nmi_handler_tbl_lo	.dsection nmi_handler_tbl_lo
nmi_handler_tbl_hi	.dsection nmi_handler_tbl_hi
	.endsection

	
	
	
	* = prg_addr(FIXED_BANK,$fffa)
	.word nmi
	* = prg_addr(FIXED_BANK,$fffe)
	.word new_irq

	
	
	
	#add_nmi_handler NORMAL, nmi._after_handler
	#add_nmi_handler COUNT, nmi._count
	
	.cerror NMI_HANDLER_NORMAL, "normal nmi handler id must be 0"
	


	.section prg_4

nmi_repair_ppuctrl
	lda $2002
	lda $04
	sta $2000
	jmp nmi._after_handler

	.endsection


	
	
	
	;;;;;;;;;;;; reset nmi handler after fadeout
	
	* = prg_addr(4,$8a54)
	jsr $eb1a
	ldx #0
	stx nmi_handler_id
	
	
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; irq

	.section prg_f
set_irq
	php
	sei

	sta $f000
	stx new_irq+1
	sty new_irq+2
	lda #$4c
	sta new_irq
	lda #2
	sta $f002

	plp
	rts



	.endsection

	
	
	
	
	
	
	
	