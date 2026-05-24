
	
PACMAN_ANIM_TIMER_MASK = 0

PACMAN_ANIM_FRAME_DELAY = 3
PACMAN_ANIM_FRAMES = 6*PACMAN_ANIM_FRAME_DELAY

PACMAN_DEAD_ANIM_FRAME = 2*PACMAN_ANIM_FRAME_DELAY
	
	
	
	
	
	
	
	* = prg_addr(FIXED_BANK-1,$da9f)
	.logical $da9f
	and #1
	beq $daa6
	rts
	.here
	
	* = prg_addr(FIXED_BANK-1,$daa6)
	.logical $daa6
	ldx $e8
	inx
	cpx #PACMAN_ANIM_FRAMES
	bcc +
	ldx #0
+	stx $e8
	rts
	.cerror * > $dab6, "too long"
	.here
	
	
	
	* = prg_addr(FIXED_BANK-1,$d9fe)
	jsr get_pacman_anim_frame
	jmp $da06
	
	
	
	* = prg_addr(FIXED_BANK-1,$d7a6)
	cmp #PACMAN_DEAD_ANIM_FRAME
	
	
	
	
	
	* = prg_addr(4,$94f6)
	.logical $94f6
	jsr get_pacman_anim_frame
	asl
	asl
	jmp $94fe
	.fill $94fe-*,$ea
	.here
	
	
	
	* = prg_addr(4,$9518)
	.logical $9518
	ldx $e8
	inx
	cpx #PACMAN_ANIM_FRAMES
	bcc +
	ldx #0
+	stx $e8
	rts
	.cerror * > $9528, "too long"
	.here
	
	
	
	


	.section prg_f
	
get_pacman_anim_frame
	ldx $e8
	lda $e9
	asl
	asl
	ora _tbl,x
	rts
	
_tbl
	.fill PACMAN_ANIM_FRAME_DELAY,0
	.fill PACMAN_ANIM_FRAME_DELAY,1
	.fill PACMAN_ANIM_FRAME_DELAY,2
	.fill PACMAN_ANIM_FRAME_DELAY,3
	.fill PACMAN_ANIM_FRAME_DELAY,2
	.fill PACMAN_ANIM_FRAME_DELAY,1
	
	.endsection

