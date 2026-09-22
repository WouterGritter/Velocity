#!/bin/bash

# Cross-compiles both natives for 32-bit big-endian PowerPC (glibc). Intended to be run inside the
# image built from debian-trixie-ppc.Dockerfile.

set -e

CROSS=powerpc-linux-gnu
OPENSSL_PREFIX=${OPENSSL_PREFIX:-/opt/ppc-openssl}

if [ ! "$CC" ]; then
  export CC=$CROSS-gcc
fi

if [ ! -d libdeflate ]; then
  echo "Cloning libdeflate..."
  git clone --branch v1.21 --single-branch https://github.com/ebiggers/libdeflate.git
fi

echo "Compiling libdeflate for ppc..."
cd libdeflate || exit
# Use a separate build directory so the host-arch build in compile-linux-compress.sh is unaffected.
rm -rf build-ppc && cmake -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=ppc -DCMAKE_C_COMPILER=$CC \
    -DCMAKE_C_FLAGS="-mcpu=750" -B build-ppc && cmake --build build-ppc --target libdeflate_static
cd ..

# -mcpu=750 targets the PowerPC 750 (G3) family, which includes the Wii's Broadway CPU. It has no
# AltiVec, so we must not let the compiler assume a newer core.
CFLAGS="-O2 -mcpu=750 -I$JAVA_HOME/include/ -I$JAVA_HOME/include/linux/ -fPIC -shared -Wl,-z,noexecstack -Wall -Werror -fomit-frame-pointer"
mkdir -p src/main/resources/linux_ppc

echo "Compiling compression native for ppc..."
$CC $CFLAGS -Ilibdeflate src/main/c/jni_util.c src/main/c/jni_zlib_deflate.c src/main/c/jni_zlib_inflate.c \
    libdeflate/build-ppc/libdeflate.a -o src/main/resources/linux_ppc/velocity-compress.so

echo "Compiling OpenSSL 3.x.x cipher native for ppc..."
$CC $CFLAGS -I$OPENSSL_PREFIX/include src/main/c/jni_util.c src/main/c/jni_cipher_openssl.c \
    -L$OPENSSL_PREFIX/lib -o src/main/resources/linux_ppc/velocity-cipher-ossl30x.so -lcrypto
