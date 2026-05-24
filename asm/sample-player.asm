	
	.section ram_stack
new_irq_base	.fill size(new_irq_src)
	.endsection
	
	
	;;;;;;;;;;;;;;;;;;;;;;; sample data
	
	* = $10010
	.logical 0
cheer_sample	.binary "../out/sample-0.raw"
target_sample	.binary "../out/sample-1.raw"
	.here
	
SAMPLES = [cheer_sample,target_sample]
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;; main player
	
	.section prg_f
	
	
reset_sample_irq
	.for i=0,i<3,i=i+1
		lda new_irq_src+i
		sta new_irq+i
	.next
	rts
	
	.endsection
	
	
	
	
	.section prg_e
	
new_irq_src	.logical new_irq_base
new_irq
	inc irq_nmi_flag
	pha
_bank = *+1
	lda #0
	sta $c000
_ptr = *+1
	lda $c000
	beq _done
	sta $4011
	inc _ptr
	beq _next_page
_ack
	sta $f001
_exit
	lda #$fe
	sta $c000
	dec irq_nmi_flag
	bpl _irq_to_nmi
	pla
	rti
	
_irq_to_nmi
	dec irq_nmi_flag
	jmp nmi._from_irq
	
_done
	;lda #0
	sta $f002
	geq _exit

_next_page	
	inc _ptr+1
	lda _ptr+1
	cmp #$e0
	bcc _ack
	lda #$c0
	sta _ptr+1
	inc _bank
	gcs _ack
	
	
irq_nmi_flag	.byte $ff
	.here
	
	
	
init_applause_sample
	ldx #0
	jsr init_sample
	jmp $df77
	
init_sample
	lda #0
	sta $f002
	jsr reset_sample_irq
	
	lda _sample_bank_tbl,x
	sta new_irq._bank
	lda _sample_lo_tbl,x
	sta new_irq._ptr
	lda _sample_hi_tbl,x
	sta new_irq._ptr+1
	
	lda #$fd
	sta $f000
	
	lda #3
	sta $f002
	
	rts
	
_sample_bank_tbl	.byte ((SAMPLES & $e000) / $2000) + 8
_sample_lo_tbl	.byte <SAMPLES
_sample_hi_tbl	.byte ((>SAMPLES) & $1f) | $c0
	
	.endsection
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	