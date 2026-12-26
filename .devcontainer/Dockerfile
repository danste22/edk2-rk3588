FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
        acpica-tools \
        bear \
        binutils-aarch64-linux-gnu \
        build-essential \
        ca-certificates \
        clangd \
        curl \
        device-tree-compiler \
        gcc-aarch64-linux-gnu \
        gettext \
        git \
        libc6-dev-arm64-cross \
        openssl \
        python3 \
        python3-pyelftools \
        rsync \
        uuid-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /work
