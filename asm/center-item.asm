

	;;;;;;;;;;; item spawning

	; reset $e6-initialization
	* = prg_addr(FIXED_BANK,$e61b)
	lda #0
	jmp $e620
	* = prg_addr(FIXED_BANK,$e58d)
	lda #0
	jmp $e592


	;;

	* = prg_addr(4, $8594)
	.logical $8594
check_center_item_spawn
	lda $e6
	bmi _not_special

	jsr get_region_round_index
	lda _special_dots_tbl,x
	cmp $e4
	beq _spawn_special

_not_special

	lda $e6
	and #$7f
	cmp #2
	bcs _not_fruit

	lsr
	lda $03
	rol
	tax
	lda _fruit_dots_tbl,x
	cmp $e4
	bne _not_fruit

_spawn_fruit
	inc $e6

	jsr _global
	jmp $8658

_spawn_special
	lda $e6
	ora #$80
	sta $e6

	jsr _global
	jmp $8677

_global
	lda #$0f
	sta $9e
	ldx #1
	jmp init_sample

_not_fruit
	rts


_fruit_dots_tbl	;same in jp/us
	.byte $1e,$46
	.byte $28,$5a
	.byte $23,$50
	.byte $32,$6e


_special_dots_tbl
	.text PN2_P7[$aa89:$aa9c]
	.text PN1_P7[$a974:$a98b]


	.cerror * > $8658, "too long"
	.here






	;;;;;;;;;;;;; eating sfx


	.section prg_f_chr_bank_0
center_item_eat_sfx
	lda #5
	cpx #$08
	beq _got
	cpx #$09
	beq _got
	lda #1
_got
	jmp $df57
	.endsection

	* = prg_addr(FIXED_BANK-1,$d9b0)
	ldx $9f
	jsr center_item_eat_sfx
	lda #$00
	sta $9e



	;;;;;;;;;;;; fruit

	.section prg_4
get_fruit_hook	;both jp and us have the same fruit order, but jp has more levels
	cpx #($8677-$8664)
	bcc +
	ldx #($8677-$8664)-1
+	lda $8664,x
	rts
	.endsection

	* = prg_addr(4, $865a)
	jsr get_fruit_hook



	;;;;;;;;;;;;; special item

	;arcade -> nes
	;$0a: speed pill	->	$08: speed pill
	;$0b: tiny power pill	->	$09: mini-power pill
	;$0c: spinning pacman	->	nothing!
	;$0d: cherries	->	$00: cherries
	;$0e: strawberry	->	$01: strawberry
	;$0f: orange	->	$02: orange
	;$10: apple	->	$03: apple
	;$11: bananas	->	$04: banana
	;$12: peach	->	$05: pink apple?
	;$13: bell	->	$06: bell
	;$14: key	->	$07: key
	;$15: galaxian	->	$0f: galaxian
	;$16: gray galaxian	->	$0f: galaxian
	;$17: gray bell	->	$11: blue bell
	;$18: gray key	->	$12: blue key
	;$19: green apple	->	$0c: green apple
	;$1a: burger	->	$0e: burger
	;$1b: coffee	->	$0b: coffee
	;$1c: ice cream	->	$0d: ice cream
	;$1d: ice cream 2	->	$10: ice cream 2
	;$1e: candy	->	$0a: candy

	; starting from $0a speed pill
ARCADE_TO_NES_CENTER_ITEM_MAP = [$08,$09,-1,$00,$01,$02,$03,$04,$05,$06,$07,$0f,$0f,$11,$12,$0c,$0e,$0b,$0d,$10,$0a]

	.section prg_4
center_item_tbl
	.for round = 0, round < USA_TOTAL_ROUNDS, round=round+1
		.byte ARCADE_TO_NES_CENTER_ITEM_MAP[PN2_P7[$aab0 + (round*2) + 2] - $0a]
		.byte ARCADE_TO_NES_CENTER_ITEM_MAP[PN2_P7[$aab0 + (round*2) + 3] - $0a]
	.next
	.for round = 0, round < JP_TOTAL_ROUNDS, round=round+1
		.byte ARCADE_TO_NES_CENTER_ITEM_MAP[PN1_P7[$a9a3 + (round*2) + 2] - $0a]
		.byte ARCADE_TO_NES_CENTER_ITEM_MAP[PN1_P7[$a9a3 + (round*2) + 3] - $0a]
	.next

	.endsection


	* = prg_addr(4, $8677)
	.logical $8677
	jsr get_region_round_index
	asl
	tax
	lda $e5
	beq +
	inx
+	lda center_item_tbl,x
	sta $9f
	ldx #4
	jmp $9bd4


	.here




