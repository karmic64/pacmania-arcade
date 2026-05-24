#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <math.h>
#include <sys/stat.h>

#include <zlib.h>

#include "fake-reader.h"
#include "furnace-module.h"


//#define FUR_DEBUG



// A-0 is the first note
#define FUR_FIRST_NOTE ((5*12)+9)

#define FUR_NOTE_C4 (9*12)

#define FUR_NOTE_OFF 180
#define FUR_NOTE_REL 181
#define FUR_MACRO_REL 182



#define FUR_MAX_ORDERS 256
#define FUR_MAX_ROWS 256
#define FUR_CHANNELS 5


typedef struct {
	unsigned pattern_length;
	unsigned orderlist_length;
	unsigned tempo;
	
	unsigned char orderlist[FUR_CHANNELS][FUR_MAX_ORDERS];
} fur_song_t;

typedef struct {
	int note;
	int instrument;
	int volume;
	int effect;
	int effect_param;
} fur_row_t;

typedef struct {
	unsigned subsong;
	unsigned channel;
	unsigned id;
	fur_row_t rows[FUR_MAX_ROWS];
} fur_pattern_t;



int is_row_blank(const fur_row_t * r) {
	if (r->note >= 0) return 0;
	if (r->instrument >= 0) return 0;
	if (r->volume >= 0) return 0;
	if (r->effect >= 0 && r->effect != 0x0b && r->effect != 0x0d && r->effect != 0xff) return 0;
	
	return 1;
}




void print_fur_row(const fur_row_t * r) {
	int note = r->note;
	int instrument = r->instrument;
	int volume = r->volume;
	int effect = r->effect;
	int effect_param = r->effect_param;
	
	if (note < 0) {
		printf("... ");
	} else if (note == FUR_NOTE_OFF) {
		printf("OFF ");
	} else if (note == FUR_NOTE_REL) {
		printf("=== ");
	} else if (note == FUR_MACRO_REL) {
		printf("REL ");
	} else {
		const char nn[] = "C-C#D-D#E-F-F#G-G#A-A#B-";
		int n = note % 12;
		int o = (note / 12) - 5;
		printf("%c%c%d ", nn[n*2], nn[n*2+1], o);
	}
	
	if (instrument < 0) {
		printf(".. ");
	} else {
		printf("%02X ", instrument);
	}
	
	if (volume < 0) {
		printf(". ");
	} else {
		printf("%01X ", volume);
	}
	
	if (effect < 0) {
		printf(".. ");
	} else {
		printf("%02X ", effect);
	}
	if (effect_param < 0) {
		printf(".. ");
	} else {
		printf("%02X ", effect_param);
	}
	
	
	putchar('\n');
}




int get_dmc_note(int original_note, unsigned c4_hz) {
	if (c4_hz) {
		//////// generic sample instrument
		
		const short dmc_note_periods[16] = {0x1ac,0x17c,0x154,0x140,0x11e,0x0fe,0x0e2,0x0d6,0x0be,0x0a0,0x08e,0x080,0x06a,0x054,0x048,0x036};
		
		double target_hz = exp2((original_note - FUR_NOTE_C4) / 12.0) * c4_hz;
		int target_period = round(NES_CLOCK / target_hz);
		
		int best_note = -1;
		int best_note_dist = INT_MAX;
		
		for (int n = 0; n < 16; n++) {
			int dist = abs(target_period - dmc_note_periods[n]);
			if (dist < best_note_dist) {
				best_note = n;
				best_note_dist = dist;
			}
		}
		
		return best_note;
	} else {
		///////// nes dpcm instrument
		int note = ((original_note - FUR_NOTE_C4) % 16);
		if (note < 0) note += 16;
		
		return note;
	}
}





/*********************************************************************/


int load_furnace_module(module_t * m, const char * module_name) {
	int exit_status = 1;
	
	unsigned char * module = NULL;
	FILE * f = NULL;
	
	z_stream zs;
	struct stat st;
	
	unsigned char * zbuf = NULL;
	size_t zbuf_size = 0;
	
	fake_reader_t fr;
	
	fur_song_t * fur_songs = NULL;
	fur_pattern_t * fur_patterns = NULL;
	unsigned * fur_sample_c4_hz = NULL;
	
	unsigned * fur_channel_usage = NULL;
	
	mod_song_t * mod_songs = NULL;
	int * mod_instrument_map = NULL;
	int * mod_sample_map = NULL;
	int * instrument_sample_map = NULL;
	unsigned * instrument_sample_c4_hz = NULL;
	
	/***************** read module into memory *****************/
	printf("Reading %s...\n", module_name);
	if (stat(module_name, &st)) {
		printf("can't stat: %s\n", strerror(errno));
		goto done;
	}
	
	f = fopen(module_name, "rb");
	if (!f) {
		printf("can't open: %s\n", strerror(errno));
		goto done;
	}
	size_t module_size = st.st_size;
	module = malloc(module_size);
	size_t bytes_read = fread(module, 1, st.st_size, f);
	if (bytes_read != module_size) {
		printf("error reading: %s\n", strerror(errno));
		goto done;
	}
	fclose(f);
	f = NULL;
	
	/**************** try decompression ******************/
	
	zbuf_size = module_size * 2;
	zbuf = malloc(zbuf_size);
	
	memset(&zs, 0, sizeof(zs));
	zs.next_in = module;
	zs.avail_in = st.st_size;
	zs.next_out = zbuf;
	zs.avail_out = zbuf_size;
	
	int z_status = inflateInit(&zs);
	if (z_status != Z_OK) {
		printf("inflate init: %s\n", zs.msg);
		goto done;
	}
	
	size_t decompressed_size = 0;
	while (1) {
		size_t old_avail_out = zs.avail_out;
		
		z_status = inflate(&zs, Z_NO_FLUSH);
		if (z_status == Z_STREAM_END) {
			break;
		} else if (z_status == Z_DATA_ERROR) {
			printf("zlib: %s  (assuming uncompressed module)\n", zs.msg);
			free(zbuf);
			goto not_zlib;
		}	else if (z_status != Z_OK) {
			printf("zlib: %s\n", zs.msg);
			inflateEnd(&zs);
			goto done;
		}
		
		decompressed_size += old_avail_out - zs.avail_out;
		
		size_t old_zbuf_size = zbuf_size;
		zbuf_size *= 2;
		zbuf = realloc(zbuf, zbuf_size);
		zs.avail_out += zbuf_size - old_zbuf_size;
		zs.next_out = zbuf + decompressed_size;
	}
	
	free(module);
	module = zbuf;
	module_size = decompressed_size;
not_zlib:
	zbuf = NULL;
	
	inflateEnd(&zs);
	
	
	
	/********************* read module header *****************/
	fr_init(&fr, module, module_size);
	
	if (fr_memcmp(&fr, "-Furnace module-", 16)) {
		puts("Bad header magic");
		goto done;
	}
	fr_skip(&fr, 16);
	unsigned module_version = fr_read16u(&fr);
	printf("Furnace module, version %u.\n", module_version);
	if (module_version < 240) {
		goto done;
	}
	fr_skip(&fr, 2);
	unsigned song_info_index = fr_read32u(&fr);
	
	
	/******************** read song info ********************/
	fr_seek(&fr, song_info_index);
	
	if (fr_memcmp(&fr, "INF2", 4)) {
		puts("Bad INF2 header");
		goto done;
	}
	fr_skip(&fr, 8);
	for (int i = 0; i < 8; i++)
		fr_read_str(&fr);
	fr_skip(&fr, 5);
	
	fr_skip(&fr, 6);
	unsigned total_chips = fr_read16u(&fr);
	unsigned first_chip_id = fr_read16u(&fr);
	unsigned first_chip_channels = fr_read16u(&fr);
	if (total_chips != 1 || first_chip_id != 0x06 || first_chip_channels != FUR_CHANNELS) {
		puts("Unsupported chip setup");
		goto done;
	}
	fr_skip(&fr, 12);
	
	unsigned total_patchbays = fr_read32u(&fr);
	fr_skip(&fr, 1 + total_patchbays*4);
	
	
	/******************* read elements *******************/
	size_t elements_index = fr_tell(&fr);
	
	size_t amt_songs = 0;
	size_t songs_index = -1;
	
	size_t amt_instruments = 0;
	size_t instruments_index = -1;
	
	size_t amt_samples = 0;
	size_t samples_index = -1;
	
	size_t amt_patterns = 0;
	size_t patterns_index = -1;
	
	size_t amt_grooves = 0;
	size_t grooves_index = -1;
	
	while (1) {
		unsigned element_type = fr_read8u(&fr);
		if (!element_type)
			break;
		
		unsigned total_elements = fr_read32u(&fr);
		size_t list_index = fr_tell(&fr);
		switch (element_type) {
			case 0x01:
				amt_songs = total_elements;
				songs_index = list_index;
				break;
			case 0x04:
				amt_instruments = total_elements;
				instruments_index = list_index;
				break;
			case 0x06:
				amt_samples = total_elements;
				samples_index = list_index;
				break;
			case 0x07:
				amt_patterns = total_elements;
				patterns_index = list_index;
				break;
			case 0x0a:
				amt_grooves = total_elements;
				grooves_index = list_index;
				break;
		}
		
		fr_skip(&fr, 4 * total_elements);
	}
	printf("%zu songs, %zu instruments, %zu samples, %zu patterns, %zu grooves\n", amt_songs, amt_instruments, amt_samples, amt_patterns, amt_grooves);
	
	
	fur_songs = malloc(amt_songs * sizeof(*fur_songs));
	fur_patterns = malloc(amt_patterns * sizeof(*fur_patterns));
	
	mod_songs = malloc(amt_songs * sizeof(*mod_songs));
	mod_instrument_map = malloc(amt_instruments * sizeof(*mod_instrument_map));
	mod_sample_map = malloc(amt_samples * sizeof(*mod_sample_map));
	instrument_sample_map = malloc(amt_instruments * sizeof(*instrument_sample_map));
	
	memset(mod_songs, 0, amt_songs * sizeof(*mod_songs));
	memset(mod_instrument_map, -1, amt_instruments * sizeof(*mod_instrument_map));
	memset(mod_sample_map, -1, amt_samples * sizeof(*mod_sample_map));
	memset(instrument_sample_map, -1, amt_instruments * sizeof(*instrument_sample_map));
	
	
	
	
	
	/********************** read base song info *********************/
	
	for (size_t sngi = 0; sngi < amt_songs; sngi++) {
		fur_song_t * fur_song = &fur_songs[sngi];
		mod_song_t * mod_song = &mod_songs[sngi];
		
		fr_seek(&fr, get32u(module + songs_index + sngi*4));
		
		if (fr_memcmp(&fr, "SNG2", 4)) {
			puts("Bad SNG2 header");
			goto done;
		}
		
		fr_skip(&fr, 14);
		
		unsigned pattern_length = fr_read16u(&fr);
		fur_song->pattern_length = pattern_length;
		unsigned orderlist_length = fr_read16u(&fr);
		fur_song->orderlist_length = orderlist_length;
		
		fr_skip(&fr, 6);
		
		unsigned speed_length = fr_read8u(&fr);
		
		unsigned tempo;
		if (speed_length <= 1) {
			tempo = fr_read16u(&fr);
			fr_skip(&fr, 15*2);
		} else {
			unsigned char gdata[0x10];
			for (unsigned i = 0; i < 0x10; i++)
				gdata[i] = fr_read16u(&fr);
			
			mod_groove_t grv;
			grv.length = speed_length;
			grv.data = gdata;
			
			tempo = add_groove(m, &grv) | (1 << 31);
		}
		fur_song->tempo = tempo;
		mod_song->tempo = tempo;
		
		fr_read_str(&fr);
		fr_read_str(&fr);
		
		for (unsigned chn = 0; chn < FUR_CHANNELS; chn++) {
			for (unsigned oi = 0; oi < orderlist_length; oi++) {
				fur_song->orderlist[chn][oi] = fr_read8u(&fr);
			}
		}
		
		for (unsigned chn = 0; chn < FUR_CHANNELS; chn++) {
			if (fr_read8u(&fr) != 1) {
				puts("unsupported effect column count");
				goto done;
			}
		}
		
		printf("song %zu: %u orders, %u rows\n", sngi, orderlist_length, pattern_length);
	}
	
	
	
	
	/******************** read base pattern info ******************/
	fur_channel_usage = malloc(amt_songs * FUR_CHANNELS * sizeof(*fur_channel_usage));
	memset(fur_channel_usage, 0, amt_songs * FUR_CHANNELS * sizeof(*fur_channel_usage));
	
	for (size_t pati = 0; pati < amt_patterns; pati++) {
		fur_pattern_t * fur_pattern = &fur_patterns[pati];
		
		fr_seek(&fr, get32u(module + patterns_index + pati*4));
		
		if (fr_memcmp(&fr, "PATN", 4)) {
			puts("Bad PATN header");
			goto done;
		}
		
		fr_skip(&fr, 8);
		
		fur_pattern->subsong = fr_read8u(&fr);
		fur_pattern->channel = fr_read8u(&fr);	// ??? according to docs, should be 16-bit?
		fur_pattern->id = fr_read16u(&fr);
		
		fr_read_str(&fr);
		
		//
		
		fur_row_t * rows = fur_pattern->rows;
		unsigned pattern_length = fur_songs[fur_pattern->subsong].pattern_length;
		memset(rows, -1, sizeof(fur_pattern->rows));
		
		unsigned current_row = 0;
		while (current_row < pattern_length) {
			fur_row_t * r = &rows[current_row];
			
			unsigned b = fr_read8u(&fr);
			if (b == 0xff) {
				break;
			} else if (b & 0x80) {
				current_row += (b & 0x7f) + 2;
			} else {
				unsigned oe0 = 0;
				unsigned oe1 = 0;
				
				if (b & 0x20) { oe0 = fr_read8u(&fr); }
				if (b & 0x40) { oe1 = fr_read8u(&fr); }
				
				if (b & 0x01) { r->note = fr_read8u(&fr); }
				if (b & 0x02) { r->instrument = fr_read8u(&fr); }
				if (b & 0x04) { r->volume = fr_read8u(&fr); }
				if (b & 0x08) { r->effect = fr_read8u(&fr); }
				if (b & 0x10) { r->effect_param = fr_read8u(&fr); }
				
				if (oe0 & 0x01) { r->effect = fr_read8u(&fr); }
				if (oe0 & 0x02) { r->effect_param = fr_read8u(&fr); }
				
				for (unsigned i = 2; i < 8; i++) {
					if (oe0 & (1 << i)) { fr_read8u(&fr); }
				}
				for (unsigned i = 0; i < 8; i++) {
					if (oe1 & (1 << i)) { fr_read8u(&fr); }
				}
				
				if (r->note >= 0 && r->note <= 180) {
					fur_channel_usage[(fur_pattern->subsong * FUR_CHANNELS) + fur_pattern->channel]++;
				}
				
				current_row++;
			}
		}
		
		
#ifdef FUR_DEBUG
		printf("subsong %u, channel %u, id %u\n", fur_pattern->subsong, fur_pattern->channel, fur_pattern->id);
		for (unsigned i = 0; i < pattern_length; i++) {
			printf("%02X ", i);
			print_fur_row(&rows[i]);
		}
#endif
	}
	
	
	
	
	
	/****************** read samples **********************/
	fur_sample_c4_hz = malloc(amt_samples * sizeof(*fur_sample_c4_hz));
	
	for (unsigned smpi = 0; smpi < amt_samples; smpi++) {
		mod_sample_t mod_sample;
		
		fr_seek(&fr, get32u(module + samples_index + smpi*4));
		
		if (fr_memcmp(&fr, "SMP2", 4)) {
			puts("Bad SMP2 header");
			goto done;
		}
		
		fr_skip(&fr, 8);
		fr_read_str(&fr);
		
		unsigned sample_length = fr_read32u(&fr);
		/*unsigned compatibility_rate =*/ fr_read32u(&fr);
		unsigned c4_rate = fr_read32u(&fr);
		
		fur_sample_c4_hz[smpi] = c4_rate;
		
		unsigned sample_depth = fr_read8u(&fr);
		if (sample_depth != 1) {
			puts("Unsupported sample depth");
			goto done;
		}
		
		fr_skip(&fr, 27);
		
		mod_sample.length = sample_length / 8;
		mod_sample.data = fr_ptr(&fr);
		mod_sample_map[smpi] = add_sample(m, &mod_sample);
	}
	
	
	
	
	/****************** read instruments ******************/
	instrument_sample_c4_hz = malloc(amt_instruments * sizeof(*instrument_sample_c4_hz));
	
	for (unsigned insi = 0; insi < amt_instruments; insi++) {
		mod_instrument_t mod_instrument;
		memset(&mod_instrument, -1, sizeof(mod_instrument));
		
		fr_seek(&fr, get32u(module + instruments_index + insi*4));
		
		if (fr_memcmp(&fr, "INS2", 4)) {
			puts("Bad INS2 header");
			goto done;
		}
		
		fr_skip(&fr, 10);
		
		unsigned instrument_type = fr_read16u(&fr);
		
		unsigned instrument_sample = 0;
		while (1) {
			char feature_code[2];
			fr_read(&fr, feature_code, 2);
			
			unsigned feature_length = fr_read16u(&fr);
			size_t feature_base = fr_tell(&fr);
			
			if (!memcmp(feature_code, "EN", 2)) {
				break;
			} else if (!memcmp(feature_code, "MA", 2)) {
				unsigned macro_header_length = fr_read16u(&fr);
				
				while (1) {
					unsigned macro_code = fr_read8u(&fr);
					if (macro_code == 0xff) {
						break;
					}
					unsigned macro_length = fr_read8u(&fr);
					unsigned macro_loop = fr_read8u(&fr);
					unsigned macro_release = fr_read8u(&fr);
					unsigned macro_mode = fr_read8u(&fr);
					unsigned macro_type = fr_read8u(&fr);
					unsigned macro_delay = fr_read8u(&fr);
					unsigned macro_speed = fr_read8u(&fr);
					fr_skip(&fr, macro_header_length - 8);
					
					unsigned macro_word_size = 1;
					switch (macro_type & 0xc0) {
						case 0x80:
							macro_word_size = 2;
							break;
						case 0xc0:
							macro_word_size = 4;
							break;
					}
					
					if (macro_code == 0 || macro_code == 1 || macro_code == 2 || macro_code == 4) {
						if (macro_type & 0x06) {
							puts("Unsupported macro type");
							goto done;
						}
						
						unsigned first_tick_length = macro_delay ? macro_delay + 1 : macro_speed;
						unsigned actual_macro_length = ((macro_length-1) * macro_speed) + first_tick_length;
						int actual_macro_loop = -1;
						
						mod_macro_t mod_macro;
						mod_macro.length = actual_macro_length;
						mod_macro.is_relative = macro_mode;
						mod_macro.data = malloc(actual_macro_length * sizeof(*mod_macro.data));
						
						unsigned maci = 0;
						for (unsigned i = 0; i < macro_length; i++) {
							if (i == macro_loop)
								actual_macro_loop = maci;
							
							int value;
							switch (macro_type & 0xc0) {
								case 0xc0:
									value = fr_read32s(&fr);
									break;
								case 0x80:
									value = fr_read16s(&fr);
									break;
								case 0x40:
									value = fr_read8s(&fr);
									break;
								default:
									value = fr_read8u(&fr);
									break;
							}
							
							if (macro_code == 1 && (value & 0xc0000000) == 0x40000000) { // arp constant notes
								unsigned note = value & 0x3fffffff;
								note -= 9;
								if (note > 0x40) {
									printf("Unsupported absolute note value %u in instrument %02X, macro code %u\n", note, insi, macro_code);
									goto done;
								}
								value = -0x80 | (note);
							}
							if (macro_code == 4) {	// 128 is used here and there, but i want 8-bit signed values...
								if (value & 1) {
									printf("Unsupported pitch value %d in instrument %02X, macro code %u\n", value, insi, macro_code);
									goto done;
								}
								value /= 2;
							}
							
							if (value < -128 || value > 64) {	// final value interferes with our macro format
								printf("Unsupported macro value %d in instrument %02X, macro code %u\n", value, insi, macro_code);
								goto done;
							}
							
							for (unsigned c = 0; c < (i ? macro_speed : first_tick_length); c++) {
								mod_macro.data[maci++] = value;
							}
						}
						mod_macro.loop_index = actual_macro_loop;
						
						void * old_data = mod_macro.data;
						
						switch (macro_code) {
							case 0:
								mod_instrument.volume_macro_id = add_macro(m, &mod_macro);
								break;
							case 1:
								mod_instrument.arp_macro_id = add_macro(m, &mod_macro);
								break;
							case 2:
								mod_instrument.duty_macro_id = add_macro(m, &mod_macro);
								break;
							case 4:
								mod_instrument.pitch_macro_id = add_macro(m, &mod_macro);
								break;
						}
						
						free(old_data);
						
					} else {
						fr_skip(&fr, macro_length * macro_word_size);
					}
				}
			} else if (!memcmp(feature_code, "SM", 2)) {
				unsigned initial_sample = fr_read16u(&fr);
				if (initial_sample < amt_samples)
					instrument_sample = initial_sample;
			}
			
			fr_seek(&fr, feature_base + feature_length);
		}
		
		instrument_sample_map[insi] = instrument_sample;
		instrument_sample_c4_hz[insi] = instrument_type == 4 ? (instrument_sample < amt_samples ? -1 : fur_sample_c4_hz[instrument_sample]) : 0;
		
		if (instrument_type == 34) {
			mod_instrument_map[insi] = add_instrument(m, &mod_instrument);
		}
	}
	
	
	
	
	
	
	/******************* create songs ****************/
	
	for (unsigned sngi = 0; sngi < amt_songs; sngi++) {
		const fur_song_t * fur_song = &fur_songs[sngi];
		mod_song_t * mod_song = &mod_songs[sngi];
		
		unsigned order = 0;
		//unsigned tempo = fur_song->tempo;
		unsigned pattern_length = fur_song->pattern_length;
		unsigned orderlist_length = fur_song->orderlist_length;
		
		//const mod_groove_t * groove = (tempo & (1<<31)) ? &m->grooves[tempo & (~(1<<31))] : NULL;
		//unsigned groove_index = 0;
		
		unsigned mod_orderlists[FUR_CHANNELS][FUR_MAX_ORDERS];
		
		mod_sequence_t mod_sequences[FUR_CHANNELS];
		memset(&mod_sequences, 0, sizeof(mod_sequences));
		
		int loop_index = 0;
		int end_early = 0;
		unsigned actual_orderlist_length = orderlist_length;
		while (order < orderlist_length) {
			// get pattern rows for this order
			fur_row_t rows[FUR_CHANNELS][FUR_MAX_ROWS];
			memset(&rows, -1, sizeof(rows));
			
			for (unsigned chni = 0; chni < FUR_CHANNELS; chni++) {
				unsigned pattern_id = fur_song->orderlist[chni][order];
				for (unsigned pati = 0; pati < amt_patterns; pati++) {
					const fur_pattern_t * fur_pattern = &fur_patterns[pati];
					if (fur_pattern->subsong == sngi && fur_pattern->channel == chni && fur_pattern->id == pattern_id) {
						memcpy(&rows[chni], fur_pattern->rows, sizeof(rows[chni]));
						break;
					}
				}
			}
			
			// initialize output pattern data
			mod_row_t mod_rows[FUR_CHANNELS][FUR_MAX_ROWS];
			memset(&mod_rows, -1, sizeof(mod_rows));
			
			mod_pattern_t mod_patterns[FUR_CHANNELS];
			memset(&mod_patterns, 0, sizeof(mod_patterns));
			
			// hunt for any pattern jump effects to find the "real" length
			unsigned actual_pattern_length = pattern_length;
			for (unsigned rowi = 0; rowi < pattern_length; rowi++) {
				for (unsigned chni = 0; chni < FUR_CHANNELS; chni++) {
					const fur_row_t * r = &rows[chni][rowi];
					int effect = r->effect;
					int effect_param = r->effect_param;
					
					if (effect == 0x0b) {
						if (effect_param < order) {
							loop_index = effect_param;
							end_early = 1;
						} else if (effect_param != order + 1) {
							printf("Unsupported 0Bxx effect in song %u, order %u, row %u\n", sngi, order, rowi);
							goto done;
						}
						actual_pattern_length = rowi + 1;
						goto actual_pattern_length_found;
					} else if (effect == 0x0d) {
						if (effect_param) {
							printf("Unsupported 0Dxx effect in song %u, order %u, row %u\n", sngi, order, rowi);
							goto done;
						}
						actual_pattern_length = rowi + 1;
						goto actual_pattern_length_found;
					} else if (effect == 0xff) {
						loop_index = -1;
						end_early = 1;
						actual_pattern_length = rowi + 1;
						goto actual_pattern_length_found;
					}
				}
			}
actual_pattern_length_found:;
			
			// process patterns
			for (unsigned chni = 0; chni < FUR_CHANNELS; chni++) {
				unsigned mod_pattern_length = 0;
				unsigned rowi = 0;
				
				while (rowi < actual_pattern_length) {
					fur_row_t * this_row = &rows[chni][rowi];
					mod_row_t * this_mod_row = &mod_rows[chni][mod_pattern_length];
					
					int mod_effect = -1;
					int mod_effect_param = -1;
					if (this_row->effect_param >= 0) {
						mod_effect_param = this_row->effect_param;
						switch (this_row->effect) {
							case 0x0b:	// already accounted for
							case 0x0d:
							case 0xff:
								break;
							case 0xe5:
								mod_effect = EFF_DETUNE;
								mod_effect_param ^= 0x80;
								break;
							case 0x03:
								mod_effect = EFF_TONEPORTA;
								break;
							case 0x12:
								mod_effect = EFF_DUTY;
								break;
							case 0xed:
								mod_effect = EFF_DELAY;
								break;
							default:
								printf("Unsupported effect %02X%02X in song %u, order %u, row %u\n", this_row->effect, this_row->effect_param, sngi, order, rowi);
						}
					}
					
					this_mod_row->length = 1;
					this_mod_row->note =
						this_row->note == FUR_NOTE_OFF ? -2
						: this_row->note < 0 ? -1
						: chni == CHN_DMC ? get_dmc_note(this_row->note, instrument_sample_c4_hz[this_row->instrument])
						: chni == CHN_NOI ? 0x0f - ((this_row->note - FUR_NOTE_C4) % 16)
						: this_row->note - FUR_FIRST_NOTE;
					this_mod_row->instrument_id = this_row->instrument < 0 ? -1 : (chni == CHN_DMC ? mod_sample_map[instrument_sample_map[this_row->instrument]] : mod_instrument_map[this_row->instrument]);
					this_mod_row->volume = this_row->volume;
					this_mod_row->effect = mod_effect;
					this_mod_row->effect_param = mod_effect_param;
					
					rowi++;
					while (rowi < actual_pattern_length && is_row_blank(&rows[chni][rowi])) {
						rowi++;
						this_mod_row->length++;
					}
					
					mod_pattern_length++;
				}
				
				mod_patterns[chni].instruments_are_remapped = chni != CHN_DMC;
				mod_patterns[chni].length = mod_pattern_length;
				mod_patterns[chni].data = mod_rows[chni];
				mod_orderlists[chni][order] = fur_channel_usage[(sngi * FUR_CHANNELS) + chni] ? add_pattern(m, &mod_patterns[chni]) : -1;
			}
			
			
			
			// done this order
			order++;
			if (end_early) {
				actual_orderlist_length = order;
				break;
			}
		}
		
		// add sequences and song
		unsigned used_tracks = 0;
		for (unsigned chni = 0; chni < FUR_CHANNELS; chni++) {
			if (fur_channel_usage[(sngi * FUR_CHANNELS) + chni]) {
				mod_sequences[chni].length = actual_orderlist_length;
				mod_sequences[chni].loop_index = loop_index;
				mod_sequences[chni].data = mod_orderlists[chni];
				
				mod_song->sequence_ids[used_tracks] = add_sequence(m, &mod_sequences[chni]);
				mod_song->channel_ids[used_tracks] = chni;
				
				used_tracks++;
			}
		}
		mod_song->tracks = used_tracks;
		
		add_song(m, mod_song);
	}
	
	
	
	
	
	
	
	
	/********************* end *******************/
	
	exit_status = 0;
	
done:
	if (f)
		fclose(f);
		
	free(module);
	free(zbuf);
	
	free(fur_songs);
	free(fur_patterns);
	free(fur_sample_c4_hz);
	
	free(fur_channel_usage);
	
	free(mod_songs);
	free(mod_instrument_map);
	free(mod_sample_map);
	free(instrument_sample_map);
	free(instrument_sample_c4_hz);
	
	return exit_status;
}


