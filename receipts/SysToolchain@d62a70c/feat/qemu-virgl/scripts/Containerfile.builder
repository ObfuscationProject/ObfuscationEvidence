# Mirrors the SysToolchain release job (ubuntu-22.04) for local qualification.
FROM docker.io/library/ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install --yes \
    build-essential gawk m4 texinfo xz-utils ninja-build pkg-config python3-venv python3-tomli \
    libglib2.0-dev libpixman-1-dev libsdl2-dev \
    python3-yaml libegl-dev libgbm-dev libdrm-dev libx11-dev libgtk-3-dev \
    ca-certificates curl git unzip bzip2 && rm -rf /var/lib/apt/lists/*
COPY xmake-v3.0.9.tar.gz /tmp/
RUN cd /tmp && mkdir xmake && tar xzf xmake-v3.0.9.tar.gz -C xmake --strip-components=1 \
    && cd xmake && ./configure && make -j8 && make install PREFIX=/usr/local && cd / && rm -rf /tmp/xmake*
ENV XMAKE_ROOT=y
