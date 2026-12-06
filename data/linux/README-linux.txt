Fuse Smooth for Linux
=====================

This is a binary distribution of Fuse Smooth for 64-bit (x86-64) Linux:
Fuse (the Free Unix Spectrum Emulator) 1.10.1 with game speed control,
which can hold games to a steady frame rate and remove the slowdown many
Spectrum games suffer when there's a lot happening on the screen. Set it
with Options > Game Speed.

For an introduction to Fuse, see README.txt. For more detailed
documentation, including the GAME SPEED section on Fuse Smooth's game
speed control, read the manual:

    man ./fuse.1

Running it
----------

Unpack the archive anywhere and run fuse from its folder:

    ./fuse

Keep the roms and lib folders next to fuse: Fuse Smooth looks for its ROM
images and other data files there.

Requirements
------------

64-bit Linux with GTK 3, SDL 2 and ALSA, which almost every desktop
distribution has installed. The program needs a version of the C library
at least as new as the one on the system it was built on; on an older
distribution, build it from source instead.

Settings
--------

Fuse Smooth keeps its settings in fuserc, and its per-game game speed
settings in fuse-gamespeed.cfg, both in ~/.config/fuse-emulator (or
$XDG_CONFIG_HOME/fuse-emulator). The settings file is shared with any
other copy of Fuse you run.

Source code
-----------

Fuse Smooth and libspectrum (which is built into the program) are free
software under the GNU General Public License, version 2 or later: see
COPYING.txt. Their source code is available from the same place as this
program.
