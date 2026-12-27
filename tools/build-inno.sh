#!/bin/bash
# Builds libdplinno.a: innoextract + the few Boost files it needs + our wrapper DPLInno.cpp. No CMake and no Boost.Build.
# Usage: build-inno.sh <innoextract dir> <boost dir> <lzma include dir> <DPLInno dir> <output dir>
# Compiler: iOS arm64 by default on a Mac; set CXX / AR_CMD to build for another machine (used for host tests).
set -euo pipefail
INNO=$1 BOOST=$2 LZMA=$3 WRAP=$4 OUT=$5
mkdir -p "$OUT/obj" "$OUT/gen"
if [ -z "${CXX:-}" ]; then
  SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
  CXX="xcrun --sdk iphoneos clang++ -arch arm64 -isysroot $SDK -miphoneos-version-min=17.0 -stdlib=libc++"
  AR_CMD="xcrun --sdk iphoneos libtool -static -o"
fi

cat > "$OUT/gen/configure.hpp" <<'H'
#ifndef INNOEXTRACT_CONFIGURE_HPP
#define INNOEXTRACT_CONFIGURE_HPP
#define INNOEXTRACT_HAVE_DYNAMIC_UTIMENSAT 0
#define INNOEXTRACT_HAVE_UTIMENSAT 0
#define INNOEXTRACT_HAVE_UTIMENSAT_d 0
#define INNOEXTRACT_HAVE_AT_FDCWD 0
#define INNOEXTRACT_HAVE_UTIMES 1
#define INNOEXTRACT_HAVE_TIMEGM 1
#define INNOEXTRACT_HAVE_GMTIME_R 1
#define INNOEXTRACT_HAVE_ISATTY 0
#define INNOEXTRACT_HAVE_IOCTL 0
#define INNOEXTRACT_HAVE_DLSYM 0
#define INNOEXTRACT_HAVE_BUILTIN_BSWAP16 1
#define INNOEXTRACT_HAVE_BUILTIN_BSWAP32 1
#define INNOEXTRACT_HAVE_BUILTIN_BSWAP64 1
#define INNOEXTRACT_HAVE_BSWAP_16 0
#define INNOEXTRACT_HAVE_BSWAP_32 0
#define INNOEXTRACT_HAVE_BSWAP_64 0
#define INNOEXTRACT_HAVE_ALIGNOF 1
#define INNOEXTRACT_HAVE_STD_CODECVT_UTF8_UTF16 0
#define INNOEXTRACT_HAVE_STD_UNIQUE_PTR 1
#define INNOEXTRACT_HAVE_DECRYPTION 0
#define INNOEXTRACT_HAVE_LZMA 1
#define INNOEXTRACT_HAVE_ICONV 0
#define INNOEXTRACT_HAVE_WIN32_CONV 0
#define INNOEXTRACT_HAVE_BUILTIN_CONV 1
#define INNOEXTRACT_HAVE_POSIX_SPAWNP 0
#define INNOEXTRACT_HAVE_UNISTD_ENVIRON 0
#define INNOEXTRACT_HAVE_FORK 0
#define INNOEXTRACT_HAVE_EXECVP 0
#define INNOEXTRACT_HAVE_WAITPID 0
#endif
H

# innoextract 6e9e34e: the magic-number loop has no end test, so a damaged .bin makes it read past the table.
python3 - "$INNO/src/stream/slice.cpp" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text(encoding="utf-8")
old, new = "for(size_t i = 0; boost::size(slice_ids); i++)", "for(size_t i = 0; i < size_t(boost::size(slice_ids)); i++)"
if new in s: print("slice.cpp: already patched")
elif s.count(old) == 1: p.write_text(s.replace(old, new), encoding="utf-8"); print("slice.cpp: magic loop bounded")
else: raise SystemExit("slice.cpp: anchor not found")
PY

FLAGS="-std=c++17 -O2 -DNDEBUG -fvisibility=hidden -fvisibility-inlines-hidden -w -D_FILE_OFFSET_BITS=64
  -DBOOST_SYSTEM_DISABLE_THREADS -DBOOST_ALL_NO_LIB -DBOOST_FILESYSTEM_STATIC_LINK=1
  -DBOOST_FILESYSTEM_DISABLE_STATX -DBOOST_FILESYSTEM_NO_CXX20_ATOMIC_REF -I$OUT/gen -I$INNO/src -I$BOOST -I$BOOST/libs/filesystem/src -I$LZMA -I$WRAP"
SRC=""
for f in crypto/{adler32,checksum,crc32,hasher,md5,sha1,sha256} loader/{exereader,offsets} \
         setup/{component,data,delete,directory,expression,file,filename,header,icon,info,ini,item,language,message,permission,registry,run,task,type,version,windows} \
         stream/{block,chunk,file,lzma,slice} util/{encoding,load,log,time} cli/{extract,goggalaxy}; do
  SRC="$SRC $INNO/src/$f.cpp"
done
for f in codecvt_error_category directory exception operations path path_traits portability unique_path utf8_codecvt_facet; do SRC="$SRC $BOOST/libs/filesystem/src/$f.cpp"; done
for f in bzip2 zlib file_descriptor; do SRC="$SRC $BOOST/libs/iostreams/src/$f.cpp"; done
SRC="$SRC $WRAP/DPLInno.cpp"

rm -f "$OUT"/obj/*.o
# Object names carry their folder: setup/file.cpp and stream/file.cpp would otherwise overwrite each other.
export CXX FLAGS OUT
# The file goes in as $1: macOS xargs -I refuses to fill in a command longer than 255 bytes.
printf '%s\n' $SRC | xargs -P "$(getconf _NPROCESSORS_ONLN)" -n 1 bash -c '
  o="$OUT/obj/$(basename "$(dirname "$1")")_$(basename "$1" .cpp).o"
  # The Boost files need this flag; everything that merely uses Boost must not have it (it changes the names).
  own=""; case "$1" in */libs/filesystem/src/*) own="-DBOOST_FILESYSTEM_SOURCE" ;; esac
  $CXX $FLAGS $own -c "$1" -o "$o" || { echo "::error::could not compile $1"; exit 255; }' _
WANT=$(printf '%s\n' $SRC | wc -l | tr -d ' '); GOT=$(ls "$OUT"/obj/*.o | wc -l | tr -d ' ')
[ "$WANT" = "$GOT" ] || { echo "::error::$GOT of $WANT objects"; exit 1; }
rm -f "$OUT/libdplinno.a"
$AR_CMD "$OUT/libdplinno.a" "$OUT"/obj/*.o
ls -l "$OUT/libdplinno.a"
