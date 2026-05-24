

#include "fake-reader.h"
#include "pacmania-nes.h"


#define PAC_FIRST_NOTE 9



/*
tune format:

$ff: restart channel
$fe $xx: set instrument
$fd: stop song
$fc: stop this channel
$e2 $xx: ??? set $05e6
$80-$fb: NO-OP
else note then duration


instrument format:
byte - $4000 value
byte - $4001 value
byte - unused	(for noise this is the $4002 value)
byte - $4003 or-value	(for noise this is the $4003 value)


starting at $808f is a transpose table
for each tune:
	for each channel:
		byte - note transpose add-value
additionally pulse 1 always has $0c subtracted, pulse 2 has $18 subtracted

*/




int load_pacmania_sfx(module_t * m, unsigned char * music_bank, unsigned sfx_id) {
	fake_reader_t fr;
	fr_init(&fr, music_bank, 0x4000);
	
	unsigned sfx_addr = (music_bank[0x0271 + sfx_id] << 0) | (music_bank[0x027e + sfx_id] << 8);
	fr_seek(&fr, sfx_addr & 0x3fff);
	
	
	
	
	return 0;
}

