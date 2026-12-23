#!/bin/sh
set -eu
export PKG_CONFIG_SYSROOT_DIR="$1"
export PKG_CONFIG_LIBDIR="$1$2/pkgconfig"
unset PKG_CONFIG_PATH
export LD_LIBRARY_PATH="$1$2"
lib="$LD_LIBRARY_PATH/liblhdcv5.so"
test "$(pkg-config --modversion lhdcv5)" = "$3"
test -f "$1/usr/share/doc/liblhdcv5/README.md"
LC_ALL=C readelf -d "$lib" | grep -F "Library soname: [liblhdcv5.so.$4]"
LC_ALL=C nm -D --defined-only "$lib" | grep ' T lhdcv5BT_encode$'
${CC:-cc} -Wall -Werror tests/smoke.c $(pkg-config --cflags --libs lhdcv5) -o "$1/smoke"
${CXX:-c++} -Wall -Werror tests/headers.cpp $(pkg-config --cflags --libs lhdcv5) -o "$1/headers"
"$1/headers"
"$1/smoke"
