ifdef COMSPEC
DOTEXE:=.exe
else
DOTEXE:=
endif

CFLAGS:=-Ofast -Wall -Wextra -flto
#CFLAGS:=-g -Wall -Wextra -flto
LDFLAGS:=-s
LDLIBS:=-lm -lz -lpng -lsamplerate

CSRCS:=$(wildcard src/*.c)
COBJS:=$(patsubst src/%.c,obj/%.obj,$(CSRCS))
CDEPS:=$(patsubst src/%.c,dep/%.dep,$(CSRCS))

CMAINS:=$(filter $(addprefix obj/,$(addsuffix .obj,make-music-data make-sample make-8x8-font make-ending-pacman)),$(COBJS))
CLIBS:=$(filter-out $(CMAINS),$(COBJS))

CEXES:=$(patsubst obj/%.obj,bin/%$(DOTEXE),$(CMAINS))

dep/%.dep: src/%.c
	$(CC) -M -MP -MF $@ -MT obj/$*.obj $<

obj/%.obj: src/%.c
	$(CC) $(CFLAGS) -c -o $@ $<

bin/%$(DOTEXE): obj/%.obj $(CLIBS)
	$(CC) $(CFLAGS) -o $@ $^ $(LDFLAGS) $(LDLIBS)



#######################################################################



ORIGINAL_SONGS:=pacpark_intro blocktown pacpark sandbox start credits gameover sandbox_intro select worldselect jungly
EXTRA_SONGS:=jungly_intro nameentry allclear
SOUND_EFFECTS:=dot fruit fright die ghost_eat powerdot jump land courage_bonus extend itemappear movecursor


#MODULES:=$(wildcard modules/*.fur)
MODULES:=$(addprefix modules/,$(addsuffix .fur, $(ORIGINAL_SONGS) $(EXTRA_SONGS) $(SOUND_EFFECTS)))
MOD_TXTS:=$(addsuffix .txt,$(MODULES))
#MOD_ROMS:=$(addsuffix .nes,$(MODULES))

MODULE_OUTS:=$(addprefix out/,music-constants.asm music-data.asm music-samples.asm)



%.fur.txt: %.fur
	furnace -txtout $@ $<

#%.fur.nes: %.fur
#	furnace -romout $@ $<



########################################################################


SAMPLE_ROM:=arcade-roms/pn2_v0.bin
SAMPLE_IDS:=0 1	# not using 2

SAMPLE_OUTS:=$(addprefix out/sample-,$(addsuffix .raw, $(SAMPLE_IDS)))


out/sample-%.raw: $(SAMPLE_ROM) bin/make-sample$(DOTEXE)
	bin/make-sample $(SAMPLE_ROM) $* $@
	
	
	
########################################################################


CHR0_ROM:=arcade-roms/pn_chr-0.bin

8X8_FONT_OUT:=out/8x8-font.chr



#######################################################################


ENDING_PACMAN_SRC:=ending-pacman.png

ENDING_PACMAN_OUTS:=$(addprefix out/ending-pacman,.chr .map .inc)





########################################################################


ASM_SRCS:=$(wildcard asm/*.asm)
MAIN_ASM_SRC:=asm/main.asm

DATE_NANOSECONDS:=$(shell date '+%N')



.PHONY: default all clean

default: main.nes
all: $(CEXES) test-rom.nes a.nes
clean:
	$(RM) $(COBJS)
	$(RM) $(CDEPS)
	$(RM) $(CEXES)
	$(RM) $(MODULE_OUTS)





$(MODULE_OUTS): bin/make-music-data$(DOTEXE) $(MODULES)
	bin/make-music-data $(MODULE_OUTS) $(MODULES)
	
$(8X8_FONT_OUT): bin/make-8x8-font$(DOTEXE) $(CHR0_ROM)
	bin/make-8x8-font $(CHR0_ROM) $(8X8_FONT_OUT)

$(ENDING_PACMAN_OUTS): bin/make-ending-pacman$(DOTEXE) $(ENDING_PACMAN_SRC)
	bin/make-ending-pacman $(ENDING_PACMAN_SRC) $(ENDING_PACMAN_OUTS)

test-rom.nes: test-rom.asm $(MODULE_OUTS) asm/music-player.asm
	64tass -a -B -f -o $@ $<
	
main.nes: $(MAIN_ASM_SRC) $(filter-out $(MAIN_ASM_SRC),$(ASM_SRCS)) $(MODULE_OUTS) $(SAMPLE_OUTS) $(8X8_FONT_OUT) ending-credits.txt $(ENDING_PACMAN_OUTS)
	64tass -DDATE_NANOSECONDS=$(DATE_NANOSECONDS) -a -B -f -o $@ $<









-include $(CDEPS)
