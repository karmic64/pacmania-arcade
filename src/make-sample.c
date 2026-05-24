#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <math.h>

#include <samplerate.h>



#define SOURCE_SAMPLE_RATE 6000.0
#define TARGET_SAMPLE_RATE (60.0988 * 262.0 / 3.0)



unsigned char sample_rom[0x10000];

int main(int argc, char * argv[]) {
	if (argc != 4) {
		puts("usage: make-sample sample-rom id out");
		return EXIT_FAILURE;
	}
	const char * sample_rom_name = argv[1];
	unsigned sample_id = strtol(argv[2], NULL, 0);
	const char * out_name = argv[3];
	
	FILE * f = NULL;
	
	float * src_data_in = NULL;
	float * src_data_out = NULL;
	
	int exit_status = EXIT_FAILURE;
	
	
	/////////////////////// read sample rom
	
	f = fopen(sample_rom_name, "rb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	
	if (fread(sample_rom, 1, sizeof(sample_rom), f) != sizeof(sample_rom)) {
		puts(strerror(errno));
		goto done;
	}
	
	fclose(f);
	f = NULL;
	
	
	/////////////////////// get sample offset and size
	
	unsigned sample_offset = (sample_rom[sample_id * 2] << 8) | (sample_rom[sample_id * 2 + 1] << 0);
	unsigned char * sample_data = &sample_rom[sample_offset];
	
	unsigned sample_length = 0;
	while (sample_data[sample_length] != 0xff) {
		sample_length++;
	}
	
	
	/////////////////////// do conversion
	
	src_data_in = malloc(sample_length * sizeof(*src_data_in));
	src_data_out = malloc(sample_length * sizeof(*src_data_out));
	
	for (unsigned i = 0; i < sample_length; i++) {
		src_data_in[i] = ((int)sample_data[i]) - 128;
	}
	
	SRC_DATA sd;
	
	sd.data_in = src_data_in;
	sd.data_out = src_data_out;
	
	sd.input_frames = sample_length;
	sd.output_frames = sample_length;
	
	sd.src_ratio = TARGET_SAMPLE_RATE / SOURCE_SAMPLE_RATE;
	
	if (src_simple(&sd, SRC_SINC_BEST_QUALITY, 1)) {
		
		goto done;
	}
	
	free(src_data_in);
	src_data_in = NULL;
	
	
	/////////////////////// write output_data
	
	f = fopen(out_name, "wb");
	if (!f) {
		puts(strerror(errno));
		goto done;
	}
	
	for (unsigned i = 0; i < sd.output_frames_gen; i++) {
		float s = src_data_out[i];
		int si = round(s);
		si += 128;
		si /= 2;
		si += 128;
		if (si < 128) si = 128;
		if (si > 255) si = 255;
		fputc(si, f);
	}
	fputc(0, f);
	
	fclose(f);
	f = NULL;
	
	
	
	///////////////////////
	
	exit_status = EXIT_SUCCESS;
	
done:
	
	if (f)
		fclose(f);
		
	free(src_data_in);
	free(src_data_out);
	
	return exit_status;
}

