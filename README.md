# Pac-Mania Arcade

This is the source code for the Pac-Mania Arcade hack for the NES. Note that many of the graphical updates were done separately from me and are thus not included in this repo. For the full version see [https://www.romhacking.net/hacks/9600/](here).

## Build requirements

- `make`
- C compiler (preferably `gcc`)
	- `zlib`
	- `libpng`
	- `libsamplerate`
- [https://tass64.sourceforge.net/](64tass)
- The original NES ROM in the main folder, named `Pac-Mania (Tengen) [!].nes` (CRC32 `e2428b3c`)
- The "[https://drive.google.com/file/d/15TVFN3Q4R4oSmBzNmF2XujOJ3nvg7S9o/view](Pac-Mania Improvement)" ROM in the main folder, named `pacmania_improvement.nes` (CRC32 `c9cfa404`)
- The ROM name `Pac-Mania Arcade.nes` is referenced in the code as well. It should be good enough to just take the final patched ROM and copy that here under that name.
- The arcade ROMs extracted to the `arcade-roms` folder (must be from a single merged `pacmania.zip` set)