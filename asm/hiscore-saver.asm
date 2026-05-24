	
	.section ram_nvram
nvram_highscores	.fill $46
	.endsection
	
	
	* = prg_addr(4,$98f5)
	jmp save_hiscore
	
	
	.section prg_4
	
save_hiscore
	inc nvram_signature
	
	ldx #size(nvram_highscores)-1
-	lda $0505,x
	sta nvram_highscores,x
	dex
	bpl -
	
	dec nvram_signature
	jmp $df77
	
	
	
	.endsection
	
	
	