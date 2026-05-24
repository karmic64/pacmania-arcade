#pragma once

#include <stdlib.h>
#include <stdint.h>
#include <string.h>


/******************* endianness-independent data reading *******************/

int16_t get16s(uint8_t *p);
uint16_t get16u(uint8_t *p);

int32_t get32s(uint8_t *p);
uint32_t get32u(uint8_t *p);




/********* "fake-reader": stream-like "I/O" on a block of memory ***********/

typedef struct {
	void *base; /* starting location */
	void *ptr; /* current location */
	void *end; /* end of data */
}	fake_reader_t;

void fr_init (fake_reader_t *fr, void *ptr, size_t size);

void *fr_ptr (fake_reader_t *fr);

size_t fr_tell (fake_reader_t *fr);

void fr_seek (fake_reader_t *fr, size_t pos);

void fr_skip (fake_reader_t *fr, int disp);

void fr_rewind (fake_reader_t *fr);


int8_t fr_read8s (fake_reader_t *fr);
uint8_t fr_read8u (fake_reader_t *fr);

int16_t fr_read16s (fake_reader_t *fr);
uint16_t fr_read16u (fake_reader_t *fr);

int32_t fr_read32s (fake_reader_t *fr);
uint32_t fr_read32u (fake_reader_t *fr);




void fr_read (fake_reader_t *fr, void *dest, size_t size);


size_t fr_strlen (fake_reader_t *fr);

int fr_memcmp (fake_reader_t *fr, void *data, size_t size);


char *fr_read_str (fake_reader_t *fr);

