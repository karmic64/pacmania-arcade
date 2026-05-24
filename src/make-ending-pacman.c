#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <setjmp.h>

#include <png.h>



#define MAX_TILES 256

unsigned amt_tiles = 0;
unsigned char tile_data[MAX_TILES][0x10];


int main(int argc, char * argv[]) {
	if (argc != 5) {
		puts("usage: make-ending-pacman png chr map inc");
		return EXIT_FAILURE;
	}
	const char * png_name = argv[1];
	const char * chr_name = argv[2];
	const char * map_name = argv[3];
	const char * inc_name = argv[4];

	FILE * f = NULL;

	png_bytep png_data = NULL;
	png_bytepp png_rows = NULL;

	png_structp png_ptr = NULL;
	png_infop info_ptr = NULL;

	unsigned char * map = NULL;

	int exit_status = EXIT_FAILURE;


	///////////////////////// read png

	f = fopen(png_name, "rb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}

	png_ptr = png_create_read_struct(PNG_LIBPNG_VER_STRING, NULL, NULL, NULL);
	if (!png_ptr)
		goto done;

	info_ptr = png_create_info_struct(png_ptr);
	if (!info_ptr)
		goto done;


	if (setjmp(png_jmpbuf(png_ptr))) {
		goto done;
	}
	png_init_io(png_ptr, f);

	png_read_info(png_ptr, info_ptr);
	unsigned png_width = png_get_image_width(png_ptr, info_ptr);
	unsigned png_height = png_get_image_height(png_ptr, info_ptr);
	unsigned png_color_type = png_get_color_type(png_ptr, info_ptr);

	if (png_height % 8)
		goto done;
	if (png_width % 8)
		goto done;
	if (png_color_type != PNG_COLOR_TYPE_PALETTE)
		goto done;

	png_set_packing(png_ptr);

	png_data = malloc(png_width * png_height);
	png_rows = malloc(png_height * sizeof(*png_rows));
	for (unsigned y = 0; y < png_height; y++)
		png_rows[y] = &png_data[y * png_width];

	png_read_image(png_ptr, png_rows);
	png_read_end(png_ptr, info_ptr);

	png_destroy_read_struct(&png_ptr, &info_ptr, NULL);

	fclose(f);
	f = NULL;



	//////////////////////// make map and tiles

	memset(&tile_data[0], 0, 0x10);	// blank tile is always the first
	amt_tiles = 1;

	unsigned map_width = png_width / 8;
	unsigned map_height = png_height / 8;

	map = malloc(map_width * map_height);

	for (unsigned my = 0; my < map_height; my++) {
		for (unsigned mx = 0; mx < map_width; mx++) {
			unsigned char this_tile[0x10];
			memset(&this_tile, 0, sizeof(this_tile));

			for (unsigned ty = 0; ty < 8; ty++) {
				for (unsigned tx = 0; tx < 8; tx++) {
					unsigned x = tx | (mx * 8);
					unsigned y = ty | (my * 8);
					unsigned c = png_rows[y][x];

					for (unsigned bpl = 0; bpl < 2; bpl++) {
						if (c & (1<<bpl)) {
							this_tile[(bpl*8) | ty] |= (0x80 >> tx);
						}
					}
				}
			}

			int match = -1;
			for (unsigned t = 0; t < amt_tiles; t++) {
				if (!memcmp(this_tile, &tile_data[t], 0x10)) {
					match = t;
					break;
				}
			}

			if (match < 0) {
				if (amt_tiles == MAX_TILES)
					goto done;

				memcpy(&tile_data[amt_tiles], this_tile, 0x10);
				match = amt_tiles++;
			}

			map[(my*map_width) + mx] = match;
		}
	}

	free(png_rows);
	free(png_data);
	png_rows = NULL;
	png_data = NULL;




	//////////////////////// write chr

	f = fopen(chr_name, "wb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	fwrite(tile_data, sizeof(*tile_data), amt_tiles, f);
	fclose(f);
	f = NULL;


	//////////////////////// write map

	f = fopen(map_name, "wb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	fwrite(map, sizeof(*map), map_height*map_width, f);
	fclose(f);
	f = NULL;


	//////////////////////// write inc

	f = fopen(inc_name, "w");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	fprintf(f,
		"\nENDING_PACMAN_WIDTH = %u"
		"\nENDING_PACMAN_HEIGHT = %u"
		,map_width
		,map_height
	);
	fclose(f);
	f = NULL;






	///////////////////////// done

	exit_status = EXIT_SUCCESS;

done:
	if (f)
		fclose(f);

	png_destroy_read_struct(&png_ptr, &info_ptr, NULL);

	free(png_rows);
	free(png_data);

	free(map);

	return exit_status;
}


