FROM arm64v8/ubuntu:latest
LABEL authors="adamkopec"
ARG NUM_PROCESSORS=8
ARG DEBIAN_FRONTEND=noninteractive
ARG OCAML_VERSION=4.14.2
ARG COQ_VERSION=8.19.2
ARG COMPCERT_CT_OCAML_VERSION=4.07.1
ARG COMPCERT_CT_COQ_VERSION=8.8.2
ARG COMPCERT_CT_MENHIR_VERSION=20181113

USER root

ARG DEBIAN_FRONTEND=noninteractive

# Intstall packages
RUN dpkg --add-architecture amd64 \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential ca-certificates clang cmake curl file git make nasm ninja-build \
        opam patch pkg-config python3 python3-venv qemu-user xz-utils \
        binutils-x86-64-linux-gnu gcc-x86-64-linux-gnu g++-x86-64-linux-gnu \
        libc6-dev-amd64-cross \
        libssl-dev zlib1g-dev libssl-dev:amd64 zlib1g-dev:amd64 \
    && rm -rf /var/lib/apt/lists/*


ENV PQDSSDIR /tmp/pqdss-toolchain
WORKDIR $PQDSSDIR

RUN opam init --bare --disable-sandboxing --yes \
    && opam switch create compcert "ocaml-base-compiler.${OCAML_VERSION}" --yes

ENV OPAMSWITCH=compcert
ENV PATH="/root/.opam/compcert/bin:/opt/compcert/bin:${PATH}"

RUN opam install --yes "coq.${COQ_VERSION}" menhir

RUN opam switch create compcert-ct \
        "ocaml-base-compiler.${COMPCERT_CT_OCAML_VERSION}" --yes \
    && opam install --switch=compcert-ct --yes \
        "coq.${COMPCERT_CT_COQ_VERSION}" "menhir.${COMPCERT_CT_MENHIR_VERSION}"

# Install valgrind.
WORKDIR $PQDSSDIR
COPY ../ct-tools/compcert /tmp/compcert
RUN cd compcert \
    && ./configure \
        -prefix /opt/compcert \
        -toolprefix x86_64-linux-gnu- \
        x86_64-linux \
    && make -j2 \
    && make install \
    && /opt/compcert/bin/ccomp -version

WORKDIR $PQDSSDIR
# Install timecop.
COPY ../ct-tools/compcert /tmp/compcert-ct
RUN opam exec --switch=compcert-ct -- \
        ./configure \
            -prefix /opt/compcert-ct \
            -toolprefix x86_64-linux-gnu- \
            x86_64-linux \
    && opam exec --switch=compcert-ct -- make -j2 \
    && opam exec --switch=compcert-ct -- make install \
    && /opt/compcert-ct/bin/ccomp -version \
    && ln -s /opt/compcert-ct/bin/ccomp /usr/local/bin/ccomp-ct

ENV CCOMP=/opt/compcert/bin/ccomp
ENV CCOMP_CT=/opt/compcert-ct/bin/ccomp
ENV CCOMP_RUNTIME_DIR=/opt/compcert/lib/compcert
ENV CCOMP_CT_RUNTIME_DIR=/opt/compcert-ct/lib/compcert
ENV CC=x86_64-linux-gnu-gcc
ENV CXX=x86_64-linux-gnu-g++
ENV AR=x86_64-linux-gnu-ar
ENV RANLIB=x86_64-linux-gnu-ranlib
ENV LINKER=x86_64-linux-gnu-gcc
ENV OPENSSL_CFLAGS="-I/usr/include -I/usr/include/x86_64-linux-gnu"
ENV OPENSSL_LIBS="-L/usr/lib/x86_64-linux-gnu -lssl -lcrypto"

CMD ["bash"]