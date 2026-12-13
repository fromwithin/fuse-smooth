#!/bin/bash
# Cross-compile Fuse Smooth for 64-bit Windows on a Debian-based Linux system,
# with libspectrum, zlib and the MinGW runtime linked in statically, and
# package it for release.
#
# Usage: build-windows.sh [--ui win32|sdl] [--sdl-dir DIR]
#                         LIBSPECTRUM_SOURCE_DIR FUSE_SMOOTH_SOURCE_DIR [OUTPUT_DIR]
#
#   --ui win32   native Windows menus and dialogs, DirectSound (the default)
#   --ui sdl     SDL 2 window with Fuse's own menus (F1), SDL sound; ships
#                SDL2.dll next to fuse.exe
#   --sdl-dir    for --ui sdl: the unpacked SDL 2 MinGW development package
#                (the SDL2-<version> folder inside it). SDL 2 releases are
#                listed after the SDL 3 ones on SDL's releases page; tested
#                with 2.32.10:
#                https://github.com/libsdl-org/SDL/releases/download/release-2.32.10/SDL2-devel-2.32.10-mingw.tar.gz
#
# OUTPUT_DIR defaults to your home folder. It ends up with:
#   fuse-smooth-VERSION-win64[-sdl]/       the folder to distribute
#   fuse-smooth-VERSION-win64[-sdl].zip    the same, zipped
#
# Needs (once): sudo apt install mingw-w64 libz-mingw-w64-dev autoconf \
#                 automake libtool pkg-config bison flex groff netpbm zip

set -e

UI=win32
SDL_DIR=
while [ $# -gt 0 ]; do
  case "$1" in
    --ui) UI=$2; shift 2 ;;
    --sdl-dir) SDL_DIR=$(realpath "$2"); shift 2 ;;
    --) shift; break ;;
    -*) echo "Unknown option $1" >&2; exit 1 ;;
    *) break ;;
  esac
done

if [ $# -lt 2 ]; then
  echo "Usage: $0 [--ui win32|sdl] [--sdl-dir DIR] LIBSPECTRUM_SOURCE_DIR FUSE_SMOOTH_SOURCE_DIR [OUTPUT_DIR]" >&2
  exit 1
fi

LIBSPECTRUM_SRC=$(realpath "$1")
FUSE_SRC=$(realpath "$2")
OUT=$(realpath "${3:-$HOME}")
HOST=x86_64-w64-mingw32
PREFIX=$HOME/dev/win64                 # where the Windows libspectrum goes
JOBS=$(nproc)

case "$UI" in
  win32)
    UI_FLAGS="--with-win32"
    UI_NAME=win32
    AUDIO=directsound
    SUFFIX=
    ;;
  sdl)
    SDL=$SDL_DIR/$HOST
    if [ -z "$SDL_DIR" ] || [ ! -f "$SDL/bin/SDL2.dll" ]; then
      echo "ERROR: --ui sdl needs --sdl-dir pointing at the unpacked SDL2-<version> folder" >&2
      exit 1
    fi
    UI_FLAGS="--without-win32 --with-sdl"
    UI_NAME=sdl2
    AUDIO=sdl
    SUFFIX=-sdl
    # SDL2.dll is shipped beside fuse.exe: name its import library by path so
    # that the otherwise fully static link doesn't take SDL's static library
    export SDL2_CFLAGS="-I$SDL/include/SDL2 -Dmain=SDL_main"
    export SDL2_LIBS="-L$SDL/lib -lmingw32 $SDL/lib/libSDL2main.a $SDL/lib/libSDL2.dll.a -mwindows"
    ;;
  *) echo "ERROR: --ui must be win32 or sdl" >&2; exit 1 ;;
esac

# Find only the Windows libraries, never the Linux ones. PKG_CONFIG_PATH is
# searched even before PKG_CONFIG_LIBDIR, so one left set for the Linux
# build would find the Linux libspectrum (whose zlib and glib-2.0 can't be
# found here)
unset PKG_CONFIG_PATH
export PKG_CONFIG_LIBDIR=$PREFIX/lib/pkgconfig:/usr/$HOST/lib/pkgconfig

# Undo any earlier configuration (Linux or Windows) of a source folder
clean_tree() {
  if [ -f Makefile ]; then make distclean > /dev/null; fi
}

echo "=== libspectrum (Windows, static, into $PREFIX)"
cd "$LIBSPECTRUM_SRC"
clean_tree
./configure --host=$HOST --prefix="$PREFIX" --with-fake-glib \
            --without-libgcrypt --without-bzip2 --disable-shared
make -j"$JOBS"
make install

echo "=== Fuse Smooth ($UI_NAME)"
cd "$FUSE_SRC"
# Regenerate the build system every time, not just in a fresh git clone: a
# configure script left from an earlier version doesn't match a newer
# configure.ac (Fuse 1.10.2 also needs ar-lib, which autogen.sh installs)
./autogen.sh
clean_tree
# libspectrum.h assumes a DLL on Windows unless LIBSPECTRUM_EXPORTS is set
# Fuse 1.10.2 links through a libtool convenience library, and libtool
# leaves the static-only libspectrum out of it, so the final link misses
# -lspectrum. LIBS goes at the end of every link line: put libspectrum and
# the libraries it needs there
LIBSPECTRUM_STATIC_LIBS=$(pkg-config --static --libs libspectrum)
./configure --host=$HOST --prefix="$PREFIX" $UI_FLAGS \
            CPPFLAGS=-DLIBSPECTRUM_EXPORTS LIBS="$LIBSPECTRUM_STATIC_LIBS" \
            | tee /tmp/fuse-configure-summary.txt

# Stop if configure didn't pick what the release should use
summary_check() {
  if ! grep -q "$1" /tmp/fuse-configure-summary.txt; then
    echo "ERROR: configure summary doesn't show '$1'" >&2
    exit 1
  fi
}
summary_check "User interface: $UI_NAME"
summary_check "Selected audio driver: $AUDIO"
summary_check "zlib support: yes"

# libtool drops a plain -static; -all-static can't go to configure
make -j"$JOBS" LDFLAGS=-all-static

# Only Windows' own DLLs (and SDL2.dll for SDL) should be needed
EXTRA_DLLS=$($HOST-objdump -p fuse.exe | sed -n 's/^\s*DLL Name: //p' |
  grep -v -i -x -E 'kernel32.dll|user32.dll|gdi32.dll|shell32.dll|comctl32.dll|comdlg32.dll|winmm.dll|ws2_32.dll|ole32.dll|msvcrt.dll|sdl2.dll' || true)
if [ -n "$EXTRA_DLLS" ]; then
  echo "ERROR: fuse.exe needs DLLs that won't be in the folder: $EXTRA_DLLS" >&2
  exit 1
fi

VER=$(sed -n 's/^m4_define(\[fuse_version\], \[\(.*\)\])/\1/p' configure.ac)
PKG=fuse-smooth-$VER-win64$SUFFIX
DEST=$OUT/$PKG
echo "=== Packaging $PKG into $OUT"
rm -rf "$DEST" "$DEST.zip"
mkdir -p "$DEST"
# SDL2.dll must be in place first: the install step keeps SDL's licence
# entry only if it finds it
if [ "$UI" = sdl ]; then cp "$SDL/bin/SDL2.dll" "$DEST/"; fi

# The HTML manual needs groff's HTML output; skip it rather than fail
if echo | groff -Thtml > /dev/null 2>&1; then GROFF_ARG=; else
  echo "Note: groff can't make HTML here, so there's no fuse.html (install groff and netpbm)"
  GROFF_ARG=GROFF=
fi
make install-win32-strip DESTDIR="$DEST" LDFLAGS=-all-static $GROFF_ARG

# Licence notices for the libraries built into fuse.exe (LICENSES.txt
# refers to them in 3rd-party)
N=$DEST/3rd-party
mkdir -p "$N"
cp "$LIBSPECTRUM_SRC/COPYING" "$N/libspectrum-COPYING.txt"
cp /usr/share/doc/libz-mingw-w64-dev/copyright "$N/zlib-copyright.txt"
cp /usr/share/doc/mingw-w64-x86-64-dev/copyright "$N/mingw-w64-copyright.txt"
cp /usr/share/doc/gcc-mingw-w64-base/copyright "$N/gcc-copyright.txt"
if [ "$UI" = sdl ]; then cp "$SDL_DIR/LICENSE.txt" "$N/SDL2-LICENSE.txt"; fi

(cd "$OUT" && zip -q -r "$PKG.zip" "$PKG")

echo
echo "Done:"
ls -l "$DEST.zip"
