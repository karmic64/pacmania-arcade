#include <stdlib.h>
#include <stdio.h>

#include "module.h"
#include "furnace-module.h"
#include "pacmania-nes.h"

int main(int argc, char * argv[]) {
	if (argc < 5) {
		puts("usage: make-music-data constants data samples furnace-module...");
		return EXIT_FAILURE;
	}
	const char * constants_name = argv[1];
	const char * data_name = argv[2];
	const char * samples_name = argv[3];
	
	
	module_t m;
	init_module(&m);
	
	for (int argi = 4; argi < argc; argi++) {
		if (load_furnace_module(&m, argv[argi]))
			return EXIT_FAILURE;
	}
	
	if (export_module(&m, constants_name, data_name, samples_name))
		return EXIT_FAILURE;
}

