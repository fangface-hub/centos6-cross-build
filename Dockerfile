# syntax=docker/dockerfile:1
FROM rockylinux:8

ARG CROSSTOOL_NG_VERSION=1.26.0
ARG TOOLCHAIN_PREFIX=/opt/x86_64-centos6-linux-gnu
ENV TOOLCHAIN_PREFIX=${TOOLCHAIN_PREFIX}
ENV PATH=${TOOLCHAIN_PREFIX}/bin:${PATH}

RUN set -eux; \
    dnf -y install dnf-plugins-core epel-release; \
    dnf config-manager --set-enabled powertools; \
    dnf -y install \
      gcc gcc-c++ make bison flex texinfo help2man \
      gmp-devel mpfr-devel libmpc-devel \
      git curl wget tar xz bzip2 unzip \
      file patch perl python3 python3-devel rsync \
      ncurses-devel libtool automake autoconf gperf \
      findutils diffutils which; \
    dnf clean all

WORKDIR /build

RUN set -eux; \
    curl -fsSL "http://crosstool-ng.org/download/crosstool-ng/crosstool-ng-${CROSSTOOL_NG_VERSION}.tar.xz" \
      | tar xJ; \
    cd "crosstool-ng-${CROSSTOOL_NG_VERSION}"; \
    ./configure --prefix=/usr/local; \
    make -j"$(nproc)"; \
    make install

COPY crosstool-ng.config /build/crosstool-ng.config

# root 実行は config 側の CT_ALLOW_BUILD_AS_ROOT(_SURE) で許可している
RUN set -eux; \
    mkdir -p /build/ct-ng-work; \
    cd /build/ct-ng-work; \
    cp /build/crosstool-ng.config defconfig; \
    DEFCONFIG=defconfig ct-ng defconfig; \
    ct-ng build; \
    cd /; \
    rm -rf /build/crosstool-ng-* /build/ct-ng-work /root/src

# 検証
RUN set -eux; \
    x86_64-centos6-linux-gnu-gcc --version; \
    x86_64-centos6-linux-gnu-g++ --version; \
    x86_64-centos6-linux-gnu-gcc -print-sysroot

WORKDIR /work
