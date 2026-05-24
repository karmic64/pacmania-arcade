#pragma once


enum {
	CHN_SQ1 = 0,
	CHN_SQ2,
	CHN_TRI,
	CHN_NOI,
	CHN_DMC
};

enum {
	EFF_DETUNE = 0,
	EFF_DUTY,
	EFF_TONEPORTA,
	EFF_DELAY
};

#define NES_CLOCK (1789773.0)

#define AMT_NOTES (7*12)



typedef struct {
	unsigned length;
	int loop_index;
	unsigned char is_relative;
	char * data;
} mod_macro_t;

typedef struct {
	int volume_macro_id;
	int arp_macro_id;
	int duty_macro_id;
	int pitch_macro_id;
} mod_instrument_t;

typedef struct {
	unsigned length;
	unsigned char * data;
} mod_sample_t;


typedef struct {
	unsigned length;
	unsigned char * data;
} mod_groove_t;

typedef struct {
	int length;
	int note;
	int instrument_id;
	int volume;
	int effect;
	int effect_param;
} mod_row_t;

typedef struct {
	unsigned char instruments_are_remapped;
	unsigned length;
	mod_row_t * data;
} mod_pattern_t;

typedef struct {
	unsigned length;
	int loop_index;
	unsigned * data;
} mod_sequence_t;

typedef struct {
	unsigned tracks;
	unsigned tempo;
	unsigned sequence_ids[5];
	unsigned char channel_ids[5];
} mod_song_t;


#define MOD_ARRAY(type, name) \
	unsigned amt_##name; \
	unsigned max_##name; \
	type * name;

typedef struct {
	MOD_ARRAY(mod_song_t, songs);
	MOD_ARRAY(mod_sequence_t, sequences);
	MOD_ARRAY(mod_pattern_t, patterns);
	MOD_ARRAY(mod_groove_t, grooves);
	
	MOD_ARRAY(mod_instrument_t, instruments);
	MOD_ARRAY(mod_sample_t, samples);
	MOD_ARRAY(mod_macro_t, macros);
}	module_t;

#undef MOD_ARRAY



void init_module(module_t * m);

unsigned add_song(module_t * m, mod_song_t * x);
unsigned add_sequence(module_t * m, mod_sequence_t * x);
unsigned add_pattern(module_t * m, mod_pattern_t * x);
unsigned add_groove(module_t * m, mod_groove_t * x);

unsigned add_instrument(module_t * m, mod_instrument_t * x);
unsigned add_sample(module_t * m, mod_sample_t * x);
unsigned add_macro(module_t * m, mod_macro_t * x);

int export_module(const module_t * m, const char * constants_name, const char * data_name, const char * samples_name);



