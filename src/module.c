#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <limits.h>
#include <math.h>

#include "module.h"
#include "fake-reader.h"


//#define MOD_DEBUG



/************************************************************************/

#define MOD_ARRAY_INIT(name, initial_max) \
	m->amt_##name = 0; \
	m->max_##name = (initial_max); \
	m->name = malloc(sizeof(*m->name) * (initial_max));

void init_module(module_t * m) {
	MOD_ARRAY_INIT(songs, 0x20);
	MOD_ARRAY_INIT(sequences, 0x100);
	MOD_ARRAY_INIT(patterns, 0x800);
	MOD_ARRAY_INIT(grooves, 0x20);
	MOD_ARRAY_INIT(instruments, 0x100);
	MOD_ARRAY_INIT(samples, 0x20);
	MOD_ARRAY_INIT(macros, 0x100);
}

#undef MOD_ARRAY_INIT





/********************************************************************************/

#define MEMCMP_ARRAYS(array, length) memcmp(a->array, b->array, (a->length) * sizeof(*a->array))

int song_cmp(const mod_song_t * a, const mod_song_t * b) {
	if (a->tracks != b->tracks) return 1;
	if (a->tempo != b->tempo) return 1;
	if (MEMCMP_ARRAYS(sequence_ids, tracks)) return 1;
	if (MEMCMP_ARRAYS(channel_ids, tracks)) return 1;
	
	return 0;
}

int sequence_cmp(const mod_sequence_t * a, const mod_sequence_t * b) {
	if (a->length != b->length) return 1;
	if (a->loop_index != b->loop_index) return 1;
	if (MEMCMP_ARRAYS(data, length)) return 1;
	
	return 0;
}

int pattern_cmp(const mod_pattern_t * a, const mod_pattern_t * b) {
	if (a->instruments_are_remapped != b->instruments_are_remapped) return 1;
	if (a->length != b->length) return 1;
	if (MEMCMP_ARRAYS(data, length)) return 1;
	
	return 0;
}

int groove_cmp(const mod_groove_t * a, const mod_groove_t * b) {
	if (a->length != b->length) return 1;
	if (MEMCMP_ARRAYS(data, length)) return 1;
	
	return 0;
}


int instrument_cmp(const mod_instrument_t * a, const mod_instrument_t * b) {
	if (a->volume_macro_id != b->volume_macro_id) return 1;
	if (a->arp_macro_id != b->arp_macro_id) return 1;
	if (a->duty_macro_id != b->duty_macro_id) return 1;
	if (a->pitch_macro_id != b->pitch_macro_id) return 1;
	
	return 0;
}

int macro_cmp(const mod_macro_t * a, const mod_macro_t * b) {
	if (a->length != b->length) return 1;
	if (a->loop_index != b->loop_index) return 1;
	if (a->is_relative != b->is_relative) return 1;
	if (MEMCMP_ARRAYS(data, length)) return 1;
	
	return 0;
}

int sample_cmp(const mod_sample_t * a, const mod_sample_t * b) {
	if (a->length != b->length) return 1;
	if (MEMCMP_ARRAYS(data, length)) return 1;
	
	return 0;
}

#undef MEMCMP_ARRAYS



#define COPY_ARRAY(array, length) \
	void * buf = malloc((x->length) * sizeof(*x->array));	\
	memcpy(buf, x->array, (x->length) * sizeof(*x->array));	\
	x->array = buf;

void null_precopy(void * x) { }

void sequence_precopy(mod_sequence_t * x) {
	COPY_ARRAY(data, length);
}

void pattern_precopy(mod_pattern_t * x) {
	COPY_ARRAY(data, length);
}

void groove_precopy(mod_groove_t * x) {
	COPY_ARRAY(data, length);
}

void sample_precopy(mod_sample_t * x) {
	COPY_ARRAY(data, length);
}

void macro_precopy(mod_macro_t * x) {
	COPY_ARRAY(data, length);
}

#undef COPY_ARRAY




#define MOD_ARRAY_ADD_FUNC(type, cmp_func, precopy_func, name) \
unsigned add_##name(module_t * m, type * x) {	\
	for (unsigned i = 0; i < m->amt_##name##s; i++) {	\
		if (!cmp_func(x, &m->name##s[i])) return i;	\
	}	\
	\
	if (m->amt_##name##s >= m->max_##name##s) {	\
		m->max_##name##s *= 2;	\
		m->name##s = realloc(m->name##s, m->max_##name##s * sizeof(type));	\
	}	\
	precopy_func(x);	\
	memcpy(&m->name##s[m->amt_##name##s], x, sizeof(type)); \
	return m->amt_##name##s ++;	\
}

MOD_ARRAY_ADD_FUNC(mod_song_t, song_cmp, null_precopy, song);
MOD_ARRAY_ADD_FUNC(mod_sequence_t, sequence_cmp, sequence_precopy, sequence);
MOD_ARRAY_ADD_FUNC(mod_pattern_t, pattern_cmp, pattern_precopy, pattern);
MOD_ARRAY_ADD_FUNC(mod_groove_t, groove_cmp, groove_precopy, groove);
MOD_ARRAY_ADD_FUNC(mod_instrument_t, instrument_cmp, null_precopy, instrument);
MOD_ARRAY_ADD_FUNC(mod_sample_t, sample_cmp, sample_precopy, sample);
MOD_ARRAY_ADD_FUNC(mod_macro_t, macro_cmp, macro_precopy, macro);

#undef MOD_ARRAY_ADD_FUNC






/**************************************************************************/

#define NOTE_RANGE 0x1c
#define NOTE_LONG 0x1c
#define NOTE_TONEPORTA 0x1d
#define NOTE_OFF 0x1e
#define NOTE_BLANK 0x1f


typedef struct {
	int value;
	unsigned count;
} histogram_entry_t;

int histogram_entry_cmp(const void * a, const void * b) {
	const histogram_entry_t * aa = (const histogram_entry_t *)a;
	const histogram_entry_t * bb = (const histogram_entry_t *)b;
	
	unsigned aaa = aa->count;
	unsigned bbb = bb->count;
	
	return (aaa < bbb) - (aaa > bbb);	// descending comparison
}


typedef struct {
	mod_row_t r;
	unsigned repeat_length;
	unsigned repeat_count;
} processed_pattern_row_t;
	
typedef struct {
	unsigned amt_top_durations;
	unsigned top_durations[4];
	
	int base_note;
	
	unsigned char instruments_are_remapped;
	
	unsigned length;
	processed_pattern_row_t * data;
} processed_pattern_t;


typedef struct {
	unsigned length;
	unsigned data[4];
	
	unsigned usage_count;
} duration_table_entry_t;

int duration_table_entry_cmp(const void * a, const void * b) {
	const duration_table_entry_t * aa = (const duration_table_entry_t *)a;
	const duration_table_entry_t * bb = (const duration_table_entry_t *)b;
	
	unsigned aaa = aa->usage_count;
	unsigned bbb = bb->usage_count;
	
	return (aaa < bbb) - (aaa > bbb);	// descending comparison
}


int export_module(const module_t * m, const char * constants_name, const char * data_name, const char * samples_name) {
	int exit_status = 1;
	FILE * f = NULL;
	
	printf(
		"output module has:\n"
		"\t%u songs,\n"
		"\t%u sequences,\n"
		"\t%u patterns,\n"
		"\t%u instruments,\n"
		"\t%u samples,\n"
		"\t%u macros\n"
		,m->amt_songs
		,m->amt_sequences
		,m->amt_patterns
		,m->amt_instruments
		,m->amt_samples
		,m->amt_macros
	);
	
	
	processed_pattern_t * processed_patterns = NULL;
	
	unsigned duration_table_length = 0;
	duration_table_entry_t * duration_table = NULL;
	
	histogram_entry_t * instrument_histogram = NULL;
	int * instrument_map = NULL;
	
	
	
	
	
	/******************* process patterns *******************/
	processed_patterns = malloc(m->amt_patterns * sizeof(*processed_patterns));
	memset(processed_patterns, 0, m->amt_patterns * sizeof(*processed_patterns));
	
	instrument_histogram = malloc(m->amt_instruments * sizeof(*instrument_histogram));
	for (unsigned insi = 0; insi < m->amt_instruments; insi++) {
		instrument_histogram[insi].value = insi;
		instrument_histogram[insi].count = 0;
	}
	
	for (unsigned pati = 0; pati < m->amt_patterns; pati++) {
		const mod_pattern_t * pattern = &m->patterns[pati];
		processed_pattern_t * processed_pattern = &processed_patterns[pati];
		
		processed_pattern_row_t * processed_rows = malloc(pattern->length * sizeof(*processed_rows));
		memset(processed_rows, -1, pattern->length * sizeof(*processed_rows));
		processed_pattern->instruments_are_remapped = pattern->instruments_are_remapped;
		processed_pattern->data = processed_rows;
		
		histogram_entry_t top_durations[256];
		for (unsigned i = 0; i < 256; i++) {
			top_durations[i].value = i;
			top_durations[i].count = 0;
		}
		
		int current_duration = -1;
		int current_instrument = -1;
		int current_volume = -1;
		
		unsigned rowi = 0;
		while (rowi < pattern->length) {
			// try detecting best repeat starting from this row
			unsigned best_repeat_length = 1;	// length of repeated segment
			unsigned best_repeat_count = 1;	// amount of times to repeat
			double best_repeat_ratio = 1.0;	// ratio of compressed size to original size
			
			unsigned cur_repeat_length = 0;	// loop through possible repeat lengths
			while ((++cur_repeat_length) <= (pattern->length - rowi) / 2) {
				unsigned repeat_count = 1;	// find the highest possible repeat count
				unsigned repeat_index = rowi + cur_repeat_length;
				while (
					(repeat_index + cur_repeat_length <= pattern->length) 
					&& !memcmp(&pattern->data[rowi], &pattern->data[repeat_index], cur_repeat_length * sizeof(*pattern->data))
				) {
					repeat_count++;
					repeat_index += cur_repeat_length;
				}
				
				if (repeat_count > 1 && (repeat_count > 2 || cur_repeat_length > 2)) {
					double this_ratio = (double)cur_repeat_length / (double)(repeat_count * cur_repeat_length);
					if (this_ratio < best_repeat_ratio) {
						best_repeat_length = cur_repeat_length;
						best_repeat_count = repeat_count;
						best_repeat_ratio = this_ratio;
					}
				}
			}
			
			// do some checks on state. if we are repeating and the state is different at the
			// end vs the beginning of the repeating block, we need to make sure it gets reset
			// at the start of the repeating block
			if (best_repeat_count > 1 && best_repeat_length > 1) {
				int end_duration = current_duration;
				int end_instrument = current_instrument;
				int end_volume = current_volume;
				
				for (unsigned subrowi = 0; subrowi < best_repeat_length; subrowi++) {
					const mod_row_t * r = &pattern->data[rowi + subrowi];
					
					end_duration = r->length;
					if (r->instrument_id > 0) end_instrument = r->instrument_id;
					if (r->volume > 0) end_volume = r->volume;
				}
				
				if (end_duration != current_duration) current_duration = -2;
				if (end_instrument != current_instrument) current_instrument = -2;
				if (end_volume != current_volume) current_volume = -2;
			}
			
			// output processed data
			for (unsigned subrowi = 0; subrowi < best_repeat_length; subrowi++) {
				const mod_row_t * r = &pattern->data[rowi];
				processed_pattern_row_t * pr = &processed_pattern->data[processed_pattern->length++];
				
				if (r->length != current_duration) {
					pr->r.length = r->length;
					current_duration = r->length;
					top_durations[r->length].count++;
				}
				
				pr->r.note = r->note;
				
				if (r->instrument_id >= 0 && r->instrument_id != current_instrument) {
					current_instrument = r->instrument_id;
					pr->r.instrument_id = r->instrument_id;
					
					if (pattern->instruments_are_remapped && r->instrument_id >= 0) {
						instrument_histogram[r->instrument_id].count++;
					}
				}
				
				if (r->volume >= 0 && r->volume != current_volume) {
					current_volume = r->volume;
					pr->r.volume = r->volume;
				}
				
				pr->r.effect = r->effect;
				pr->r.effect_param = r->effect_param;
				
				if (subrowi) {
					pr->repeat_length = 0;
					pr->repeat_count = 0;
				} else {
					pr->repeat_length = best_repeat_length;
					pr->repeat_count = best_repeat_count;
				}
				
				rowi++;
			}
			
			rowi += best_repeat_length * (best_repeat_count - 1);
		}
		
		// set top durations for this pattern
		qsort(&top_durations, 256, sizeof(*top_durations), histogram_entry_cmp);
		for (unsigned i = 0; i < 256; i++) {
			unsigned value = top_durations[i].value;
			unsigned count = top_durations[i].count;
			
			if (!count || processed_pattern->amt_top_durations >= 4)
				break;
			
			processed_pattern->top_durations[processed_pattern->amt_top_durations++] = value;
		}
		
		// set base note for this pattern
		unsigned best_base_note = 0;
		unsigned best_base_note_matches = 0;
		for (int bn = 0; bn < AMT_NOTES - NOTE_RANGE; bn++) {
			unsigned matches = 0;
			for (unsigned rowi = 0; rowi < processed_pattern->length; rowi++) {
				int note = processed_pattern->data[rowi].r.note;
				int effect = processed_pattern->data[rowi].r.effect;
				
				if (effect != 0x03 && note >= 0 && note >= bn && note < bn + NOTE_RANGE) {
					matches++;
				}
			}
			if (matches > best_base_note_matches) {
				best_base_note = bn;
				best_base_note_matches = matches;
			}
		}
		processed_pattern->base_note = best_base_note;
	}
	
	
	/********* create the duration table ********/
	duration_table = malloc(m->amt_patterns * sizeof(*duration_table));
	memset(duration_table, 0, m->amt_patterns * sizeof(*duration_table));
	
	for (unsigned target_length = 4; target_length >= 1; target_length--) {
		for (unsigned pati = 0; pati < m->amt_patterns; pati++) {
			const processed_pattern_t * pattern = &processed_patterns[pati];
			unsigned length = pattern->amt_top_durations;
			if (length == target_length) {
				int encompassed_duration_entry = -1;
				
				for (unsigned duri = 0; duri < duration_table_length; duri++) {
					const duration_table_entry_t * dur = &duration_table[duri];
					unsigned encompassed = 0;
					for (unsigned i = 0; i < length; i++) {
						unsigned hunt = pattern->top_durations[i];
						for (unsigned di = 0; di < dur->length; di++) {
							if (dur->data[di] == hunt) {
								encompassed++;
								break;
							}
						}
					}
					if (encompassed == length) {
						encompassed_duration_entry = duri;
						break;
					}
				}
				
				if (encompassed_duration_entry >= 0) {
					duration_table[encompassed_duration_entry].usage_count++;
				} else {
					duration_table_entry_t * dur = &duration_table[duration_table_length++];
					dur->length = length;
					for (unsigned i = 0; i < length; i++) {
						dur->data[i] = pattern->top_durations[i];
					}
					dur->usage_count = 1;
				}
			}
		}
	}
	
	qsort(duration_table, m->amt_patterns, sizeof(*duration_table), duration_table_entry_cmp);
	
	
	
	/************ create instrument map *************/
	qsort(instrument_histogram, m->amt_instruments, sizeof(*instrument_histogram), histogram_entry_cmp);
	
	instrument_map = malloc(m->amt_instruments * sizeof(*instrument_map));
	for (unsigned i = 0; i < m->amt_instruments; i++) {
		instrument_map[instrument_histogram[i].value] = i;
	}
	
	
	
	
	
	
	
	
	/*************** write constants file *****************/
	f = fopen(constants_name, "w");
	if (!f) {
		printf("%s: %s\n", constants_name, strerror(errno));
		goto done;
	}
	
	fprintf(f,
		"MUS_AMT_SONGS = %u\n"
		"MUS_AMT_SEQUENCES = %u\n"
		"MUS_AMT_PATTERNS = %u\n"
		"MUS_AMT_INSTRUMENTS = %u\n"
		"MUS_AMT_SAMPLES = %u\n"
		"MUS_AMT_MACROS = %u\n"
		,m->amt_songs
		,m->amt_sequences
		,m->amt_patterns
		,m->amt_instruments
		,m->amt_samples
		,m->amt_macros
	);
	
	fclose(f);
	f = NULL;
	
	
	
	/*************** write data file ********************/
		
	f = fopen(data_name, "w");
	if (!f) {
		printf("%s: %s\n", data_name, strerror(errno));
		goto done;
	}
	
	
	/***** write misc data *****/
	
	fprintf(f, "\nmus_volume_tbl: .text x\"");
	for (unsigned v1 = 0; v1 <= 0x0f; v1++) {
		for (unsigned v2 = 0; v2 <= 0x0f; v2++) {
			fprintf(f, "%02X", (unsigned)ceil((v1 / 15.0) * (v2 / 15.0) * 15.0));
		}
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_period_tbl_lo: .text x\"");
	for (int n = 0; n < AMT_NOTES; n++) {
		double freq = exp2((n - 49.0 + 1.0) / 12.0) * 440.0;
		int period = round(NES_CLOCK / freq / 32.0) - 1;
		fprintf(f, "%02X", (period >> 0) & 0xff);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_period_tbl_hi: .text x\"");
	for (int n = 0; n < AMT_NOTES; n++) {
		double freq = exp2((n - 49.0 + 1.0) / 12.0) * 440.0;
		int period = round(1789773.0 / freq / 32.0) - 1;
		fprintf(f, "%02X", (period >> 8) & 0xff);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_duration_tbl: .text x\"");
	for (unsigned duri = 0; duri < (duration_table_length > 0x40 ? 0x40 : duration_table_length); duri++) {
		const duration_table_entry_t * dur = &duration_table[duri];
		fprintf(f, "%02X%02X%02X%02X", dur->data[0], dur->data[1], dur->data[2], dur->data[3]);
	}
	fprintf(f, "\"");
	
	
	
	
	/***** write instruments *****/
	fprintf(f, "\n;;\n;; Instruments\n;;");
	
	fprintf(f, "\nmus_ins_volume_macro_tbl: .text x\"");
	for (unsigned insi_premap = 0; insi_premap < m->amt_instruments; insi_premap++) {
		unsigned insi = instrument_histogram[insi_premap].value;
		
		const mod_instrument_t * ins = &m->instruments[insi];
		int macro_id = ins->volume_macro_id;
		fprintf(f, "%02X", macro_id + 1);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_ins_arp_macro_tbl: .text x\"");
	for (unsigned insi_premap = 0; insi_premap < m->amt_instruments; insi_premap++) {
		unsigned insi = instrument_histogram[insi_premap].value;
		
		const mod_instrument_t * ins = &m->instruments[insi];
		int macro_id = ins->arp_macro_id;
		fprintf(f, "%02X", macro_id + 1);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_ins_duty_macro_tbl: .text x\"");
	for (unsigned insi_premap = 0; insi_premap < m->amt_instruments; insi_premap++) {
		unsigned insi = instrument_histogram[insi_premap].value;
		
		const mod_instrument_t * ins = &m->instruments[insi];
		int macro_id = ins->duty_macro_id;
		fprintf(f, "%02X", macro_id + 1);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_ins_pitch_macro_tbl: .text x\"");
	for (unsigned insi_premap = 0; insi_premap < m->amt_instruments; insi_premap++) {
		unsigned insi = instrument_histogram[insi_premap].value;
		
		const mod_instrument_t * ins = &m->instruments[insi];
		int macro_id = ins->pitch_macro_id;
		fprintf(f, "%02X", macro_id + 1);
	}
	fprintf(f, "\"");
	
	fprintf(f, "\nmus_ins_pitch_is_relative_tbl: .text x\"");
	for (unsigned insi_premap = 0; insi_premap < m->amt_instruments; insi_premap++) {
		unsigned insi = instrument_histogram[insi_premap].value;
		
		const mod_instrument_t * ins = &m->instruments[insi];
		int macro_id = ins->pitch_macro_id;
		const mod_macro_t * mac = macro_id >= 0 ? &m->macros[macro_id] : NULL;
		fprintf(f, "%02X", mac ? mac->is_relative : 0);
	}
	fprintf(f, "\"");
	
	
	/***** write sample info *****/
	fprintf(f, "\n;;\n;; Samples\n;;");
	
	fprintf(f, "\nmus_samp_address_tbl: %s ", m->amt_samples ? ".byte" : "");
	for (unsigned smpi = 0; smpi < m->amt_samples; smpi++) {
		if (smpi)
			fputc(',', f);
		fprintf(f, "(mus_sample_%u & $3fff) / $40", smpi);
	}
	
	fprintf(f, "\nmus_samp_length_tbl: .text x\"");
	for (unsigned smpi = 0; smpi < m->amt_samples; smpi++) {
		unsigned sample_length = m->samples[smpi].length;
		if (sample_length % 0x10 > 0x01) {
			sample_length += 0x10;
		}
		sample_length /= 0x10;
		
		fprintf(f, "%02X", sample_length);
	}
	fprintf(f, "\"");
	
	
	/***** write macros *****/
	fprintf(f, "\n;;\n;; Macros\n;;");
	
	fprintf(f, "\nmus_macro_ptr_tbl_lo: .byte ");
	for (unsigned maci = 0; maci < m->amt_macros; maci++) {
		if (maci)
			fputc(',', f);
		fprintf(f, "<mus_macro_%u-1", maci);
	}
	
	fprintf(f, "\nmus_macro_ptr_tbl_hi: .byte ");
	for (unsigned maci = 0; maci < m->amt_macros; maci++) {
		if (maci)
			fputc(',', f);
		fprintf(f, ">mus_macro_%u-1", maci);
	}
	
	unsigned char * macro_end_offsets = malloc(m->amt_macros * sizeof(macro_end_offsets));
	unsigned char * macro_loop_offsets = malloc(m->amt_macros * sizeof(macro_loop_offsets));
	for (unsigned maci = 0; maci < m->amt_macros; maci++) {
		const mod_macro_t * mac = &m->macros[maci];
		const unsigned length = mac->length;
		const unsigned loop = mac->loop_index;
		
		unsigned actual_length = 0;
		int actual_loop = -1;
		
		fprintf(f, "\nmus_macro_%u: .text x\"", maci);
		for (unsigned i = 0; i < length; ) {
			if (i == loop) {
				actual_loop = actual_length;
			}
			
			int v = mac->data[i];
			
			unsigned count = 1;
			while (1) {
				unsigned ci = i + count;
				if (ci >= length || ci == loop || mac->data[ci] != v)
					break;
				count++;
			}
			i += count;
			
			while (count > 0) {
				unsigned this_count = count > 0x40 ? 0x40 : count;
				
				if (count > 2) {
					fprintf(f, "%02X%02X", this_count - 2 + 0x40, v & 0xff);
					actual_length += 2;
				} else {
					for (unsigned z = 0; z < this_count; z++) {
						fprintf(f, "%02X", v & 0xff);
						actual_length++;
					}
				}
				
				count -= this_count;
			}
		}
		fprintf(f, "\"");
		
		if (actual_length > 255) {
			printf("macro %u is too long! (%u bytes)\n", maci, actual_length);
			free(macro_end_offsets);
			free(macro_loop_offsets);
			goto done;
		}
		
		macro_end_offsets[maci] = actual_length + 1;
		macro_loop_offsets[maci] = actual_loop < 0 ? 0 : actual_loop + 1;
	}
	
	fprintf(f, "\nmus_macro_end_offs_tbl: .text x\"");
	for (unsigned maci = 0; maci < m->amt_macros; maci++) {
		fprintf(f, "%02X", macro_end_offsets[maci]);
	}
	fprintf(f, "\"");
	free(macro_end_offsets);
	
	fprintf(f, "\nmus_macro_loop_offs_tbl: .text x\"");
	for (unsigned maci = 0; maci < m->amt_macros; maci++) {
		fprintf(f, "%02X", macro_loop_offsets[maci]);
	}
	fprintf(f, "\"");
	free(macro_loop_offsets);
	
	
	/********** write songs *********/
	fprintf(f, "\n;;\n;; Songs\n;;");
	
	fprintf(f, "\nmus_song_ptr_tbl_lo: .byte ");
	for (unsigned sngi = 0; sngi < m->amt_songs; sngi++) {
		if (sngi)
			fputc(',', f);
		fprintf(f, "<mus_song_%u", sngi);
	}
	
	fprintf(f, "\nmus_song_ptr_tbl_hi: .byte ");
	for (unsigned sngi = 0; sngi < m->amt_songs; sngi++) {
		if (sngi)
			fputc(',', f);
		fprintf(f, ">mus_song_%u", sngi);
	}
	
	fprintf(f, "\nmus_song_tempo_tbl: .text x\"");
	for (unsigned sngi = 0; sngi < m->amt_songs; sngi++) {
		const mod_song_t * sng = &m->songs[sngi];
		unsigned tempo = sng->tempo;
		
		fprintf(f, "%02X", (tempo & (1<<31)) ? (0x80 | (tempo & (~(1<<31)))) : tempo);
	}
	fprintf(f, "\"");
	
	for (unsigned sngi = 0; sngi < m->amt_songs; sngi++) {
		const mod_song_t * sng = &m->songs[sngi];
		unsigned tracks = sng->tracks;
		
		fprintf(f, "\nmus_song_%u: .text x\"", sngi);
		for (unsigned i = 0; i < tracks; i++) {
			fprintf(f, "%02X%02X", sng->channel_ids[i], sng->sequence_ids[i]);
		}
		fprintf(f, "ff\"");
	}
	
	
	/********** write grooves ***********/
	fprintf(f, "\n;;\n;; Grooves\n;;");
	
	fprintf(f, "\nmus_groove_ptr_tbl: %s ", m->amt_grooves ? ".word" : "");
	for (unsigned grvi = 0; grvi < m->amt_grooves; grvi++) {
		if (grvi)
			fputc(',', f);
		fprintf(f, "mus_groove_%u", grvi);
	}
	
	for (unsigned grvi = 0; grvi < m->amt_grooves; grvi++) {
		const mod_groove_t * grv = &m->grooves[grvi];
		unsigned length = grv->length;
		
		fprintf(f, "\nmus_groove_%u: .text x\"", grvi);
		for (unsigned i = 0; i < length; i++) {
			fprintf(f, "%02X", grv->data[i]);
		}
		fprintf(f, "00\"");
	}
	
	
	/********** write sequences *********/
	fprintf(f, "\n;;\n;; Sequences\n;;");
	
	fprintf(f, "\nmus_seq_ptr_tbl_lo: .byte ");
	for (unsigned seqi = 0; seqi < m->amt_sequences; seqi++) {
		if (seqi)
			fputc(',', f);
		fprintf(f, "<mus_seq_%u", seqi);
	}
	
	fprintf(f, "\nmus_seq_ptr_tbl_hi: .byte ");
	for (unsigned seqi = 0; seqi < m->amt_sequences; seqi++) {
		if (seqi)
			fputc(',', f);
		fprintf(f, ">mus_seq_%u", seqi);
	}
	
	for (unsigned seqi = 0; seqi < m->amt_sequences; seqi++) {
		const mod_sequence_t * seq = &m->sequences[seqi];
		unsigned length = seq->length;
		int loop_index = seq->loop_index;
		
		fprintf(f, "\nmus_seq_%u: .byte ", seqi);
		for (unsigned i = 0; i < length; i++) {
			unsigned pattern_id = seq->data[i];
			fprintf(f, ">mus_pattern_%u,<mus_pattern_%u,", pattern_id, pattern_id);
		}
		fprintf(f, "%u", loop_index < 0 ? 0x7f : loop_index);
	}
	
	
	/********** write patterns *********/
	fprintf(f, "\n;;\n;; Patterns\n;;");
	
	for (unsigned pati = 0; pati < m->amt_patterns; pati++) {
#ifdef MOD_DEBUG
		printf("\n------------------- PROCESSING PATTERN %u.", pati);
#endif
		
		const processed_pattern_t * pat = &processed_patterns[pati];
		
		// find best duration table index for this pattern
		const duration_table_entry_t * best_duration = NULL;
		unsigned best_duration_index = 0;
		unsigned best_duration_matches = 0;
		for (unsigned duri = 0; duri < (duration_table_length > 0x40 ? 0x40 : duration_table_length); duri++) {
			const duration_table_entry_t * dur = &duration_table[duri];
			unsigned matches = 0;
			for (unsigned rowi = 0; rowi < pat->length; rowi++) {
				int length = pat->data[rowi].r.length;
				if (length > 0) {
					for (unsigned di = 0; di < dur->length; di++) {
						if (dur->data[di] == length) {
							matches++;
							break;
						}
					}
				}
			}
			
			if (matches > best_duration_matches) {
				best_duration = dur;
				best_duration_index = duri;
				best_duration_matches = matches;
			}
		}
		
#ifdef MOD_DEBUG
		printf(" BASE NOTE %u. DURATION INDEX %u.", pat->base_note, best_duration_index);
#endif
		
		
		// write the output data
		fprintf(f, "\nmus_pattern_%u: .text x\"%02X%02X", pati, best_duration_index * 4, pat->base_note);
		
		unsigned current_duration_code = 0xa0;
		int current_saved_duration = -1;
		
		unsigned repeating_rows_left = 0;
		unsigned current_repeat_count;
		unsigned current_repeat_index = 0;
		
		for (unsigned rowi = 0; rowi < pat->length; rowi++) {
			const processed_pattern_row_t * r = &pat->data[rowi];
#ifdef MOD_DEBUG
			printf(
				"\nROW %03u: "
				"length %d  "
				"note %d  "
				"instrument %d  "
				"volume %d  "
				"effect %d  "
				"param %d  "
				" (repeat length %d count %d)"
				""
				,rowi
				,r->r.length
				,r->r.note
				,r->r.instrument_id
				,r->r.volume
				,r->r.effect
				,r->r.effect_param
				,r->repeat_length
				,r->repeat_count
			);
#endif
			
			// start of a repeating block?
			unsigned repeat_count = r->repeat_count;
			unsigned repeat_length = r->repeat_length;
			if (repeat_count > 1) {
				repeating_rows_left = repeat_length;
				current_repeat_count = repeat_count;
				fprintf(f, "\"\nmus_pattern_%u_repeat_%u: .text x\"", pati, current_repeat_index);
			}
			
			// place effects
			int effect = r->r.effect;
			int effect_param = r->r.effect_param;
			if (effect_param >= 0) {
				switch (effect) {
					case EFF_DELAY:
						fprintf(f, "%02X", 0xf8 + effect_param);
						break;
					case EFF_DUTY:
						fprintf(f, "f8%02X", effect_param);
						break;
					case EFF_DETUNE:
						fprintf(f, "f7%02X", effect_param);
						break;
				}
			}
			
			// place instrument changes
			int instrument = r->r.instrument_id;
			if (instrument >= 0) {
				int mapped_instrument = pat->instruments_are_remapped ? instrument_map[instrument] : instrument;
				if (mapped_instrument >= 0x26) {
					fprintf(f, "f6%02X", mapped_instrument);
				} else if (mapped_instrument >= 0) {
					fprintf(f, "%02X", 0xd0 + mapped_instrument);
				}
			}
			
			// place volume changes
			int volume = r->r.volume;
			if (volume >= 0) {
				fprintf(f, "%02X", 0xc0 + volume);
			}
			
			// place notes and durations
			int note = r->r.note;
			int length = r->r.length;
			
			unsigned note_duration_byte = 0;
			int write_full_duration = 0;
			int write_full_note = 0;
			int write_toneporta_speed = 0;
			
			if (length >= 0) {
				int found_duration_index = -1;
				if (best_duration) {
					for (unsigned di = 0; di < best_duration->length; di++) {
						if (length == best_duration->data[di]) {
							found_duration_index = di;
							break;
						}
					}
				}
				
				if (found_duration_index >= 0) {
					current_duration_code = found_duration_index << 5;
				} else if (length != current_saved_duration) {
					current_duration_code = 0x80;
					current_saved_duration = length;
					write_full_duration = 1;
				} else {
					current_duration_code = 0xa0;
				}
			}
			note_duration_byte |= current_duration_code;
			
			if (note == -2) {
				note_duration_byte |= 0x1d;
			} else if (effect == EFF_TONEPORTA && effect_param > 0) {
				note_duration_byte |= 0x1c;
				write_full_note = 1;
				write_toneporta_speed = 1;
			} else if (note >= pat->base_note && note < pat->base_note + NOTE_RANGE) {
				note_duration_byte |= note - pat->base_note;
			} else if (note >= 0) {
				note_duration_byte |= 0x1e;
				write_full_note = 1;
			} else {
				note_duration_byte |= 0x1f;
			}
			
			fprintf(f, "%02X", note_duration_byte);
			if (write_full_duration)
				fprintf(f, "%02X", current_saved_duration);
			if (write_toneporta_speed)
				fprintf(f, "%02X", effect_param);
			if (write_full_note)
				fprintf(f, "%02X", note);
				
			if (current_duration_code == 0x80)	//acknowledge...
				current_duration_code = 0xa0;
			
			// place repeat commands if needed
			if (repeating_rows_left) {
				if (!(--repeating_rows_left)) {
					fprintf(f, "fe%02X\",(mus_pattern_%u_repeat_%u-mus_pattern_%u),x\"", current_repeat_count - 1, pati, current_repeat_index++, pati);
				}
			}
		}
		
		fprintf(f, "ff\"");
	}
	
	
	
	
	fclose(f);
	f = NULL;
	
	
	
	
	
	/*************** write samples file *****************/
	f = fopen(samples_name, "w");
	if (!f) {
		printf("%s: %s\n", samples_name, strerror(errno));
		goto done;
	}
	
	for (unsigned smpi = 0; smpi < m->amt_samples; smpi++) {
		const mod_sample_t * smp = &m->samples[smpi];
		unsigned sample_length = smp->length;
		const unsigned char * sample_data = smp->data;
		
		fprintf(f, "\t.align $40\nmus_sample_%u: .text x\"", smpi);
		for (unsigned i = 0; i < sample_length; i++)
			fprintf(f, "%02X", sample_data[i]);
		while (sample_length % 0x10 != 0x01) {
			fprintf(f, "55");
			sample_length++;
		}
		fprintf(f, "\"\n");
	}
	
	fclose(f);
	f = NULL;
	
	
	
	/**************** done ****************/
	
	exit_status = 0;
	
done:
	if (f)
		fclose(f);
	
	if (processed_patterns) {
		for (unsigned i = 0; i < m->amt_patterns; i++) {
			free(processed_patterns[i].data);
		}
	}
	free(processed_patterns);
	
	free(duration_table);
	
	free(instrument_histogram);
	free(instrument_map);
	
	return exit_status;
}







