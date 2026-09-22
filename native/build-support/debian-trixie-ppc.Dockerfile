# Cross-compilation image for 32-bit big-endian PowerPC (e.g. the Nintendo Wii running wii-linux).
# Docker has no linux/ppc platform, so this image runs on x86_64 and uses Debian's powerpc cross
# toolchain. Debian 13 ships glibc 2.41, so the resulting binaries run on any newer glibc.
FROM debian:trixie-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc-powerpc-linux-gnu \
    libc6-dev-powerpc-cross \
    openjdk-21-jdk-headless \
    ca-certificates \
    curl \
    git \
    cmake \
    make \
    perl \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Debian no longer carries a powerpc libssl-dev, so cross-build OpenSSL 3.0 LTS to link against.
# The 3.0 ABI is forward-compatible with every later 3.x release.
ARG OPENSSL_VERSION=3.0.16
RUN curl -fsSL https://github.com/openssl/openssl/releases/download/openssl-$OPENSSL_VERSION/openssl-$OPENSSL_VERSION.tar.gz \
      | tar -xz -C /tmp \
    && cd /tmp/openssl-$OPENSSL_VERSION \
    && ./Configure linux-ppc --cross-compile-prefix=powerpc-linux-gnu- --prefix=/opt/ppc-openssl \
       --libdir=lib shared no-tests \
    && make -j"$(nproc)" build_libs \
    && make install_dev \
    && cd / && rm -rf /tmp/openssl-$OPENSSL_VERSION

ENV JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64

# Create a non-root user
RUN useradd -m -s /bin/bash -u 1000 -U user
USER user
