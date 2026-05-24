#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>




unsigned char src_data[0x20000];


int main(int argc, char * argv[]) {
	if (argc != 3) {
		
		return EXIT_FAILURE;
	}
	const char * src_name = argv[1];
	const char * out_name = argv[2];
	
	FILE * f = NULL;
	
	int exit_status = EXIT_FAILURE;
	
	
	////////////////////////////
	
	f = fopen(src_name, "rb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	if (fread(src_data, 1, sizeof(src_data), f) != sizeof(src_data)) {
		puts(strerror(errno));
		goto done;
	}
	fclose(f);
	f = NULL;
	
	
	
	/////////////////////////////
	
	f = fopen(out_name, "wb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	
	for (unsigned c = 0; c < 0x43; c++) {
		unsigned char * cd;
		if (c < 0x3b)
			cd = &src_data[0x2000 + (c * 8 * 8)];
		else if (c == 0x3b)
			cd = &src_data[0x2000 + (0x20 * 8 * 8)];
		else if (c >= 0x3c)
			cd = &src_data[0x400 + ((c-0x3c) * 8 * 8)];
		
		if (c == 0x20) {	// 0x20 must be blank
			for (unsigned i = 0; i < 0x10; i++)
				fputc(0, f);
		} else {
			for (unsigned bpl = 0; bpl < 2; bpl++) {
				for (unsigned y = 0; y < 8; y++) {
					unsigned b = 0;
					for (unsigned x = 0; x < 8; x++) {
						unsigned color = cd[((7-x) * 8) + y];
						
						if (color == 0)
							color = 1;
						else if (color == 1)
							color = 2;
						else if (color == 2)
							color = 0;
							
						if (color & (1 << bpl)) {
							b |= (0x80 >> x);
						}
					}
					fputc(b, f);
				}
			}
		}
	}
	
	
	
	fclose(f);
	f = NULL;
	
	
	
	/////////////////////////////
	
	exit_status = EXIT_SUCCESS;
	
done:	
	if (f) fclose(f);
	
	return exit_status;
}
