#!/bin/bash
#
# This script installs and configures valgrind.

# Make sure the script is being executed with superuser privileges.
if [[ "${UID}" -ne 0 ]]
then
  echo 'Please, run with sudo or as root.'
  exit 1
fi

NUM_PROCESSORS=8

if ! ./autogen.sh
then
  echo 'Valgrind could not be prepared for configuration.'
  exit 1
fi

# if ! ./configure --prefix=/usr/share/valgrind
if ! ./configure --prefix=/usr --datadir=/usr/share/doc/valgrind-3.27-GIT
then
  echo 'Valgrind could not be configured.'
  exit 1
fi

if ! make -j$NUM_PROCESSORS
then
  echo 'Valgrind could not be built.'
  exit 1
fi

if ! make install
then
  echo 'Valgrind could not be installed.'
  exit 1
fi

exit 0
