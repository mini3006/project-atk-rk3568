FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 LC_ALL=C.UTF-8
RUN apt-get -o Acquire::Retries=4 update && apt-get -o Acquire::Retries=4 install -y --no-install-recommends \
    ca-certificates git git-lfs curl wget rsync openssh-client unzip zip xz-utils lz4 lzop bzip2 zstd file \
    bc bison build-essential ccache chrpath cmake cpio diffstat device-tree-compiler e2fsprogs \
    libmpc-dev libgmp-dev libmpfr-dev libbz2-dev libffi-dev libexpat1-dev libxml2-dev \
    bsdmainutils xxd libtool-bin libreadline-dev libsqlite3-dev iputils-ping procps socat \
    expect fakeroot fakechroot flex gawk gettext kmod autoconf automake libtool m4 pkg-config \
    lib32ncurses6 lib32stdc++6 lib32z1 libelf-dev libssl-dev libgnutls28-dev liblz4-dev libncurses-dev \
    libfdt-dev libglib2.0-dev libxml2-utils libxml-parser-perl libyaml-dev libusb-1.0-0-dev \
    dosfstools mtools ninja-build meson parted patchelf p7zip-full python-is-python3 python3-dev \
    python3-pip python3-pyelftools python3-pycryptodome python3-serial python3-jinja2 python3-ply \
    python3-setuptools python3-venv qemu-user-static sudo swig texinfo u-boot-tools uuid-dev \
    vim-common xsltproc zlib1g-dev tree time locales jq adb fastboot debootstrap live-build \
    && printf '#include <openssl/ssl.h>\n#include <gmp.h>\n#include <mpc.h>\n#include <ncurses.h>\n' | gcc -x c -fsyntax-only - \
    && rm -rf /var/lib/apt/lists/*
ARG BUILDER_UID
RUN useradd -u "$BUILDER_UID" -m -s /bin/bash builder
USER builder
WORKDIR /work
CMD ["bash", "/src/scripts/cloud-build.sh"]
