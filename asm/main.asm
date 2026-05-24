	.enc "ascii"
	.cdef " ~",$20
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; source rom
	
	;.binary "../Pac-Mania (Tengen) [!].nes",0,$c010
	.binary "../Pac-Mania Arcade.nes",0,$c010
	
	* = $1c010
	;.binary "../Pac-Mania (Tengen) [!].nes",$c010
	.binary "../Pac-Mania Arcade.nes",$1c010
	
	* = $04
	.byte $08	;128k prg
	.byte $04	;32k chr
	.byte $03 | ((26 & $0f) << 4)
	.byte $00 | ((26 & $f0) << 0)
	
	
PN2_P7 = binary("../arcade-roms/pn2_p7.bin")
PN1_P7 = binary("../arcade-roms/pacmaniaj/pn1_p7.bin")

PN_CHR0 = binary("../arcade-roms/pn_chr-0.bin")



CHR_ROM_BASE = $20010


	* = $554b
	.byte $c4	;fix tile error in pacman's park
	* = CHR_ROM_BASE+$05e7
	.byte $10	;fix bad pixel in block town
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; sections
	
FIXED_BANK = $0f
	
prg_addr	.function bank, addr
	.endf (bank*$2000)+$10 + (addr&$1fff)
	
	;;;; ram
	
	.virtual $0100
	.dsection ram_stack
	.cerror * > $01e0, "too long"
	.endv
	
	.virtual $05d0
	.dsection ram_music_extras
	.cerror * > $05e7, "too long"
	.endv
	
	.virtual $6000
ram_sram	.dsection ram_sram
	.align $100
ram_nvram	.dsection ram_nvram
	.align $100
sram_end
	.cerror * > $8000, "too long"
	.endv
	
	;;;; prg
	
	* = prg_addr(0, $800b)
	.logical $800b
	.dsection mus_data
	.dsection prg_0
	.cerror * > $c000, "too long"
	.here
	
	* = prg_addr(4, $9cfb)
	.logical $9cfb
	.dsection prg_4
	.cerror * > $a000, "too long"
	.here
	
	* = prg_addr(5, $b523)
	.logical $b523
	.dsection prg_5
	.cerror * > $c000, "too long"
	.here
	
	* = $c010
	.logical $8000
	;.byte $03
	.dsection prg_6
	.cerror * > $c000, "too long"
	.here
	
	* = prg_addr(FIXED_BANK-1, $df77)
	.logical $df77
	.dsection prg_e_mute
	.dsection prg_e
	.cerror * > $e000, "too long"
	.here
	
	* = prg_addr(FIXED_BANK, $e000)
	.logical $e000
	* = $e000
	.dsection prg_f_prg_bank
	.dsection prg_f_prg_bank_0
	.cerror * > $e025, "too long"
	* = $e025
	.dsection prg_f_chr_bank
	.dsection prg_f_chr_bank_0
	.cerror * > $e044, "too long"
	* = $eb66
	.dsection prg_f_joy
	.dsection prg_f_joy_0
	.cerror * > $eba5, "too long"
	* = $ecc2
	.dsection prg_f
	.cerror * > $f000, "too long"
	* = $f000
	.dsection prg_f_music
	.dsection mus_code
	.cerror * > $fffa, "too long"
	.here
	
	
	
	
	;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;; includes
	
	;; music main
	
	.include "../out/music-constants.asm"
	.include "music-player.asm"
	
	.section prg_0
	.include "../out/music-data.asm"
	.endsection
	
	.section prg_f_music
	.include "../out/music-samples.asm"
	.endsection
	
	;; 
	
	.include "reset.asm"
	.include "interrupts.asm"
	.include "mapper-hacks.asm"
	.include "joy.asm"
	.include "custom-shared.asm"
	.include "errors.asm"
	
	.include "game-settings.asm"
	.include "hiscore-saver.asm"
	.include "jp-boot.asm"
	
	.include "title-screen.asm"
	.include "options-menu.asm"
	.include "sound-test.asm"

	.include "level-select.asm"
	.include "cutscenes.asm"
	
	.include "object-speeds.asm"
	.include "pacman-anim.asm"
	.include "ghosts.asm"
	.include "center-item.asm"
	.include "power-pill.asm"
	.include "level-palette.asm"
	.include "game-over.asm"
	.include "level-complete.asm"

	.include "ending.asm"
	
	.include "music-extras.asm"
	.include "sample-player.asm"
	
	
