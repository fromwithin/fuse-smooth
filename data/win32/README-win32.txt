Fuse Smooth for Windows
=======================

This is a binary distribution of Fuse Smooth for Windows: Fuse (the Free
Unix Spectrum Emulator) 1.10.1 with game speed control, which can hold
games to a steady frame rate and remove the slowdown many Spectrum games
suffer when there's a lot happening on the screen. Set it with Options >
Game Speed.

For an introduction to Fuse, see README.txt. For more detailed
documentation, including the GAME SPEED section on Fuse Smooth's game
speed control, read fuse.html.

Requirements
------------

A 64-bit version of Windows.

Files
-----

fuse.exe is the emulator itself. Keep the roms and lib folders next to it:
Fuse Smooth looks for its ROM images and other data files there.

Libraries
---------

Fuse Smooth is built with its libraries included in fuse.exe, so there are
no DLLs to install or keep alongside it, except in the SDL version, which
has SDL2.dll next to fuse.exe (keep them together). fuse.exe contains code
from these components:

    libspectrum
    zlib
    winpthreads
    GCC runtime

See LICENSES.txt for copyright and license details.

Fuse Smooth keeps its settings in fuse.cfg, and its per-game game speed
settings in fuse-gamespeed.cfg, both in your user profile folder
(C:\Users\<your name>).

For build instructions, see INSTALL in the Fuse source tree.
