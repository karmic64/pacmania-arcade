#include "fake-reader.h"


/******************* endianness-independent data reading *******************/

int16_t get16s(uint8_t *p) { return p[0] | (p[1] << 8); }
uint16_t get16u(uint8_t *p) { return p[0] | (p[1] << 8); }

int32_t get32s(uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | (p[3] << 24); }
uint32_t get32u(uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | (p[3] << 24); }




/********* "fake-reader": stream-like "I/O" on a block of memory ***********/

void fr_init (fake_reader_t *fr, void *ptr, size_t size)
{
	fr->base = ptr;
	fr->ptr = ptr;
	fr->end = ptr + size;
}

void *fr_ptr (fake_reader_t *fr)
{
	return fr->ptr;
}

size_t fr_tell (fake_reader_t *fr)
{
	return fr->ptr - fr->base;
}

void fr_seek (fake_reader_t *fr, size_t pos)
{
	fr->ptr = fr->base + pos;
}

void fr_skip (fake_reader_t *fr, int disp)
{
	fr->ptr += disp;
}

void fr_rewind (fake_reader_t *fr)
{
	fr->ptr = fr->base;
}


int8_t fr_read8s (fake_reader_t *fr)
{
	int8_t v = *(int8_t *)fr->ptr;
	fr_skip(fr,1);
	return v;
}
uint8_t fr_read8u (fake_reader_t *fr)
{
	uint8_t v = *(uint8_t *)fr->ptr;
	fr_skip(fr,1);
	return v;
}

int16_t fr_read16s (fake_reader_t *fr)
{
	int16_t v = get16s(fr->ptr);
	fr_skip(fr,2);
	return v;
}
uint16_t fr_read16u (fake_reader_t *fr)
{
	uint16_t v = get16u(fr->ptr);
	fr_skip(fr,2);
	return v;
}

int32_t fr_read32s (fake_reader_t *fr)
{
	int32_t v = get32s(fr->ptr);
	fr_skip(fr,4);
	return v;
}
uint32_t fr_read32u (fake_reader_t *fr)
{
	uint32_t v = get32u(fr->ptr);
	fr_skip(fr,4);
	return v;
}



void fr_read (fake_reader_t *fr, void *dest, size_t size)
{
	memcpy(dest, fr->ptr, size);
	fr_skip(fr, size);
}


size_t fr_strlen (fake_reader_t *fr)
{
	return strlen(fr->ptr);
}

int fr_memcmp (fake_reader_t *fr, void *data, size_t size)
{
	return memcmp(fr->ptr, data, size);
}


char *fr_read_str (fake_reader_t *fr)
{
	char *ptr = fr->ptr;
	fr_skip(fr, fr_strlen(fr)+1);
	return ptr;
}

