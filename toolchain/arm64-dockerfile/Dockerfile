FROM arm64v8/ubuntu:latest
LABEL authors="adamkopec"
ARG NUM_PROCESSORS=8

USER root

ARG DEBIAN_FRONTEND=noninteractive

# Intstall packages
RUN apt-get update   && \
    apt-get install -y --no-install-recommends graphviz sudo  \
        clang libc6-dbg gcc g++ texinfo m4 automake xz-utils  python3  \
        git make binutils wget build-essential libssl-dev gpg-agent  \
        libffi-dev cmake flex bison software-properties-common \
        zlib1g-dev pkg-config gdb z3 libgmp3-dev time


ENV PQDSSDIR /tmp/pqdss-toolchain
WORKDIR $PQDSSDIR


# Install valgrind.
COPY ../ct-tools/valgrind-git /tmp/valgrind
RUN chmod u+x /tmp/valgrind/build.sh && \
    (cd /tmp/valgrind && /tmp/valgrind/build.sh)  && \
    rm -r /tmp/valgrind

WORKDIR $PQDSSDIR
# Install timecop.
COPY ../ct-tools/timecop /tmp/timecop
RUN chmod u+x /tmp/timecop/install.sh && \
    /tmp/timecop/install.sh           && \
    rm -r /tmp/timecop

ENV PATH="/usr/share/valgrind/bin:$PATH"