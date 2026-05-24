
	* = $0010
	;.byte 0
	* = $4010
	;.byte 1	;THIS BYTE IS READ AS A TILEMAP ENTRY!!
	* = $8010
	;.byte 2



	.section prg_f
	

vrc4_chr_bankswitch	.macro	
		sty \1
		.if \2
			tya
		.endif
		lsr
		lsr
		lsr
		lsr
		sta (\1)+2
	.endm
	
set_chr_bank
	.comment
	pha
	#vrc4_chr_bankswitch $b000, 1
	iny
	#vrc4_chr_bankswitch $b004, 1
	iny
	#vrc4_chr_bankswitch $c000, 1
	iny
	#vrc4_chr_bankswitch $c004, 1
	pla
	tay
	#vrc4_chr_bankswitch $d000, 0
	iny
	#vrc4_chr_bankswitch $d004, 1
	iny
	#vrc4_chr_bankswitch $e000, 1
	iny
	#vrc4_chr_bankswitch $e004, 1
	rts	
	.endc
	
	sty $d000
	iny
	sty $d002
	iny
	sty $d001
	iny
	sty $d003
	tay
	sty $e000
	iny
	sty $e002
	iny
	sty $e001
	iny
	sty $e003
	rts
	
	
	
	
	
	.endsection
	
	


	.section ram_stack
current_prg_bank	.byte ?
	.endsection

	
	.section prg_f_prg_bank
set_prg_bank
	and #$06
	lsr
_set
	sta current_prg_bank
	sta $8000
	rts
	.endsection
	
	
	.section prg_f_chr_bank
	jmp set_chr_bank
	.endsection
	
	
	
	
	* = prg_addr(4,$9312)
	.logical $9312
	ldy #$ec
	sty $e000
	iny
	sty $e002
	iny
	sty $e001
	.fill $9322-*, $ea
	.here
	
	
	
	
	
	
