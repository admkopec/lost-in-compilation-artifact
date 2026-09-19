FROM arm64v8/ubuntu:latest
LABEL authors="adamkopec"
ARG NUM_PROCESSORS=8

ARG DEBIAN_FRONTEND=noninteractive
ARG NUM_PROCESSORS=8
ARG OCAML_VERSION=4.14.2
ARG COQ_VERSION=8.19.2
ARG COMPCERT_CT_OCAML_VERSION=4.07.1
ARG COMPCERT_CT_COQ_VERSION=8.8.2
ARG COMPCERT_CT_MENHIR_VERSION=20181113

USER root

RUN sed -i '/^Types: deb$/a Architectures: arm64' \
        /etc/apt/sources.list.d/ubuntu.sources \
    && printf '%s\n' \
        'Types: deb' \
        'URIs: http://archive.ubuntu.com/ubuntu/' \
        'Suites: noble noble-updates noble-backports' \
        'Components: main universe restricted multiverse' \
        'Architectures: amd64' \
        'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
        '' \
        'Types: deb' \
        'URIs: http://security.ubuntu.com/ubuntu/' \
        'Suites: noble-security' \
        'Components: main universe restricted multiverse' \
        'Architectures: amd64' \
        'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
        > /etc/apt/sources.list.d/ubuntu-amd64.sources \
    && dpkg --add-architecture amd64 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates clang cmake curl file git make nasm ninja-build \
        opam patch pkg-config python3 python3-venv qemu-user valgrind xz-utils \
        binutils-x86-64-linux-gnu gcc-x86-64-linux-gnu g++-x86-64-linux-gnu \
        libc6-dev-amd64-cross \
        libssl-dev zlib1g-dev libssl-dev:amd64 zlib1g-dev:amd64 \
    && rm -rf /var/lib/apt/lists/*

# Give the AMD64 development headers and libraries an explicit cross-build
# location. They remain installed by dpkg under /usr; these links provide the
# stable sysroot paths used by the experiment metadata and documentation.
RUN mkdir -p /opt/amd64-sysroot/usr/lib \
    && ln -s /usr/include /opt/amd64-sysroot/usr/include \
    && ln -s /usr/lib/x86_64-linux-gnu \
        /opt/amd64-sysroot/usr/lib/x86_64-linux-gnu

# Install the same poisoning and public-message helpers used by the original
# Timecop harnesses. The Valgrind package above supplies their client headers.
COPY ct-tools/timecop /tmp/timecop
RUN chmod u+x /tmp/timecop/install.sh \
    && /tmp/timecop/install.sh \
    && rm -r /tmp/timecop

RUN opam init --bare --disable-sandboxing --yes \
    && opam switch create compcert "ocaml-base-compiler.${OCAML_VERSION}" --yes \
    && opam install --switch=compcert --yes "coq.${COQ_VERSION}" menhir \
    && opam switch create compcert-ct-preserving \
        "ocaml-base-compiler.${COMPCERT_CT_OCAML_VERSION}" --yes \
    && opam install --switch=compcert-ct-preserving --yes \
        "coq.${COMPCERT_CT_COQ_VERSION}" \
        "menhir.${COMPCERT_CT_MENHIR_VERSION}"

COPY ct-tools/compcert /opt/src/compcert-3.17
WORKDIR /opt/src/compcert-3.17
RUN grep -qx 'version=3.17' VERSION \
    && opam exec --switch=compcert -- \
        ./configure \
            -prefix /opt/compcert-3.17 \
            -toolprefix x86_64-linux-gnu- \
            x86_64-linux \
    && opam exec --switch=compcert -- make -j"${NUM_PROCESSORS}" \
    && opam exec --switch=compcert -- make install \
    && /opt/compcert-3.17/bin/ccomp -version \
    && ln -s /opt/compcert-3.17 /opt/compcert \
    && ln -s /opt/compcert-3.17/bin/ccomp /usr/local/bin/ccomp-3.17

COPY ct-tools/compcert-ct /opt/src/compcert-ct-preserving
WORKDIR /opt/src/compcert-ct-preserving
RUN grep -qx 'version=3.4' VERSION \
    && opam exec --switch=compcert-ct-preserving -- \
        ./configure \
            -prefix /opt/compcert-ct-preserving \
            -toolprefix x86_64-linux-gnu- \
            x86_64-linux \
    && opam exec --switch=compcert-ct-preserving -- make depend \
    && opam exec --switch=compcert-ct-preserving -- make -j"${NUM_PROCESSORS}" \
    && opam exec --switch=compcert-ct-preserving -- make install \
    && /opt/compcert-ct-preserving/bin/ccomp -version \
    && ln -s /opt/compcert-ct-preserving /opt/compcert-ct \
    && ln -s /opt/compcert-ct-preserving /opt/compcert-ct-preserv \
    && ln -s /opt/compcert-ct-preserving/bin/ccomp \
        /usr/local/bin/ccomp-ct-preserving \
    && ln -s /opt/compcert-ct-preserving/bin/ccomp \
        /usr/local/bin/ccomp-ct

ENV CCOMP=/opt/compcert-3.17/bin/ccomp
ENV CCOMP_CT=/opt/compcert-ct-preserving/bin/ccomp
ENV CCOMP_CT_PRESERVING=/opt/compcert-ct-preserving/bin/ccomp
ENV CCOMP_RUNTIME_DIR=/opt/compcert-3.17/lib/compcert
ENV CCOMP_CT_RUNTIME_DIR=/opt/compcert-ct-preserving/lib/compcert
ENV CCOMP_CT_PRESERVING_RUNTIME_DIR=/opt/compcert-ct-preserving/lib/compcert
ENV CC=x86_64-linux-gnu-gcc
ENV CXX=x86_64-linux-gnu-g++
ENV AR=x86_64-linux-gnu-ar
ENV RANLIB=x86_64-linux-gnu-ranlib
ENV LINKER=x86_64-linux-gnu-gcc
ENV OPENSSL_CFLAGS="-I/opt/amd64-sysroot/usr/include -I/opt/amd64-sysroot/usr/include/x86_64-linux-gnu"
ENV OPENSSL_LIBS="-L/opt/amd64-sysroot/usr/lib/x86_64-linux-gnu -lssl -lcrypto"
ENV PATH="/opt/compcert-3.17/bin:/opt/compcert-ct-preserving/bin:${PATH}"

WORKDIR /workspace
CMD ["bash"]
