#!/bin/bash
# Build Fuse Smooth for Linux with libspectrum linked in statically, and
# package it for release.
#
# Usage: build-linux.sh [--ui gtk|sdl]
#                       LIBSPECTRUM_SOURCE_DIR FUSE_SMOOTH_SOURCE_DIR [OUTPUT_DIR]
#
#   --ui gtk   GTK 3 menus and dialogs, ALSA sound, SDL 2 joysticks (the default)
#   --ui sdl   SDL 2 window with Fuse's own menus (F1), SDL sound
#
# OUTPUT_DIR defaults to your home folder. It ends up with:
#   fuse-smooth-VERSION-linux-x86_64[-sdl]/         the folder to distribute
#   fuse-smooth-VERSION-linux-x86_64[-sdl].tar.gz   the same, packed
#   fuse-VERSION.tar.gz                             the source tarball (make dist)
#
# Needs (once): sudo apt install libgtk-3-dev libsdl2-dev libasound2-dev \
#                 libpng-dev zlib1g-dev autoconf automake libtool pkg-config \
#                 bison flex

set -e

UI=gtk
while [ $# -gt 0 ]; do
  case "$1" in
    --ui) UI=$2; shift 2 ;;
    --) shift; break ;;
    -*) echo "Unknown option $1" >&2; exit 1 ;;
    *) break ;;
  esac
done

case "$UI" in
  gtk) UI_FLAGS=; UI_NAME=gtk3; AUDIO=alsa; SUFFIX= ;;
  sdl) UI_FLAGS=--with-sdl; UI_NAME=sdl2; AUDIO=sdl; SUFFIX=-sdl ;;
  *) echo "ERROR: --ui must be gtk or sdl" >&2; exit 1 ;;
esac

if [ $# -lt 2 ]; then
  echo "Usage: $0 [--ui gtk|sdl] LIBSPECTRUM_SOURCE_DIR FUSE_SMOOTH_SOURCE_DIR [OUTPUT_DIR]" >&2
  exit 1
fi

LIBSPECTRUM_SRC=$(realpath "$1")
FUSE_SRC=$(realpath "$2")
OUT=$(realpath "${3:-$HOME}")
PREFIX=$HOME/dev/linux-static          # where the static libspectrum goes
JOBS=$(nproc)

# Make sure nothing from a Windows build session leaks in
unset PKG_CONFIG_LIBDIR

# Undo any earlier configuration (Linux or Windows) of a source folder
clean_tree() {
  if [ -f Makefile ]; then make distclean > /dev/null; fi
}

echo "=== libspectrum (static, into $PREFIX)"
cd "$LIBSPECTRUM_SRC"
clean_tree
./configure --prefix="$PREFIX" --disable-shared \
            --without-libgcrypt --without-bzip2
make -j"$JOBS"
make install

echo "=== Fuse Smooth ($UI_NAME)"
cd "$FUSE_SRC"
# Regenerate the build system every time, not just in a fresh git clone: a
# configure script left from an earlier version doesn't match a newer
# configure.ac (Fuse 1.10.2 also needs ar-lib, which autogen.sh installs)
./autogen.sh
clean_tree
# Fuse 1.10.2 links through a libtool convenience library, and libtool
# leaves the static-only libspectrum out of it, so the final link misses
# -lspectrum. LIBS goes at the end of every link line: put libspectrum and
# the libraries it needs there
export PKG_CONFIG_PATH="$PREFIX/lib/pkgconfig"
LIBSPECTRUM_STATIC_LIBS=$(pkg-config --static --libs libspectrum)
./configure $UI_FLAGS LIBS="$LIBSPECTRUM_STATIC_LIBS" | tee /tmp/fuse-configure-summary.txt

# Stop if configure didn't pick what the release should use
summary_check() {
  if ! grep -q "$1" /tmp/fuse-configure-summary.txt; then
    echo "ERROR: configure summary doesn't show '$1' - is a -dev package missing?" >&2
    exit 1
  fi
}
summary_check "User interface: $UI_NAME"
summary_check "Joystick support: yes"
summary_check "Selected audio driver: $AUDIO"
summary_check "zlib support: yes"

make -j"$JOBS"

VER=$(sed -n 's/^m4_define(\[fuse_version\], \[\(.*\)\])/\1/p' configure.ac)
PKG=fuse-smooth-$VER-linux-x86_64$SUFFIX
echo "=== Packaging $PKG into $OUT"
rm -rf "$OUT/$PKG" "$OUT/$PKG.tar.gz"
mkdir -p "$OUT/$PKG/roms" "$OUT/$PKG/lib"
cp fuse "$OUT/$PKG/"
strip "$OUT/$PKG/fuse"
cp roms/*.rom roms/README.copyright "$OUT/$PKG/roms/"
cp lib/*.bmp lib/*.png lib/*.scr "$OUT/$PKG/lib/"
cp man/fuse.1 data/linux/README-linux.txt "$OUT/$PKG/"
for f in README AUTHORS ChangeLog COPYING; do cp "$f" "$OUT/$PKG/$f.txt"; done
# The SDL version draws its own menus, with this font
if [ "$UI" = sdl ]; then
  mkdir -p "$OUT/$PKG/ui/widget"
  cp ui/widget/fuse.font "$OUT/$PKG/ui/widget/"
fi
tar -C "$OUT" -czf "$OUT/$PKG.tar.gz" "$PKG"

echo "=== Source tarball"
make dist
mv "fuse-$VER.tar.gz" "$OUT/"

echo
echo "Done:"
ls -l "$OUT/$PKG.tar.gz" "$OUT/fuse-$VER.tar.gz"
