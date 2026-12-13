# fuse-smooth

Fuse Smooth: the Fuse ZX Spectrum emulator with game speed control (games
held to a steady target frame rate). Its RetroArch core is
github.com/fromwithin/fuse-smooth-libretro, which shares the game speed code
(`spectrum.c` here, `fuse/spectrum.c` there).

Read `tools/HANDOVER.md` in fuse-smooth-libretro before starting (add that
repository if it isn't here): it covers how game speed works, both
repositories, building and releasing on every platform, testing, and where
work stands, including the planned merge of upstream Fuse 1.10.2. The game
speed design is described in the comment at the top of its code in
`spectrum.c`.

## Rules

- Ask Mike before any full recompile or release rebuild: he may have more
  changes to add first.
- Keep game speed changes in step with the core's copy of `spectrum.c`.
- Settings that have been in a public release need handling if they change
  or go; ones that never shipped can simply be removed.

## Quick reference

- `scripts/build-linux.sh [--ui gtk|sdl]` and
  `scripts/build-windows.sh [--ui win32|sdl] [--sdl-dir DIR]` build
  libspectrum and Fuse Smooth and package a release; the comments at the top
  list what they need.
- A fresh clone needs `autoreconf -f -i -I m4` before `./configure`.
- The version number is in `configure.ac` (`fuse_version`), `ChangeLog` and
  the `.TH` line of `man/fuse.1`.
