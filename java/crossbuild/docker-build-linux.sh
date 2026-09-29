#!/usr/bin/env bash
# Copyright (c) Facebook, Inc. and its affiliates. All Rights Reserved.

set -e
#set -x

# Set job parallelism to 1 (none) if it is not defined in the environment
if [ -z "${J}" ]; then
  J=1
fi

# just in-case this is run outside Docker
mkdir -p /rocksdb-local-build

rm -rf /rocksdb-local-build/{*,.[!.]*,..?*}
cp -r /rocksdb-host/. /rocksdb-local-build
pushd /rocksdb-local-build

# Detect and enable scl devtoolset if available
SCL_DEVTOOLSET=""
if hash scl 2>/dev/null; then
  # Check for scl devtoolsets in order of preference (newer first)
  if scl --list | grep -q 'gcc-toolset-13'; then
    SCL_DEVTOOLSET="gcc-toolset-13"
  elif scl --list | grep -q 'gcc-toolset-12'; then
    SCL_DEVTOOLSET="gcc-toolset-12"
  elif scl --list | grep -q 'devtoolset-12'; then
    SCL_DEVTOOLSET="devtoolset-12"
  elif scl --list | grep -q 'devtoolset-11'; then
    SCL_DEVTOOLSET="devtoolset-11"
  elif scl --list | grep -q 'devtoolset-10'; then
    SCL_DEVTOOLSET="devtoolset-10"
  elif scl --list | grep -q 'devtoolset-9'; then
    SCL_DEVTOOLSET="devtoolset-9"
  elif scl --list | grep -q 'devtoolset-8'; then
    SCL_DEVTOOLSET="devtoolset-8"
  elif scl --list | grep -q 'devtoolset-7'; then
    SCL_DEVTOOLSET="devtoolset-7"
  elif scl --list | grep -q 'devtoolset-2'; then
    SCL_DEVTOOLSET="devtoolset-2"
  fi
fi

# Build with scl devtoolset if available, otherwise use system compiler
if [ -n "$SCL_DEVTOOLSET" ]; then
  echo "Using scl $SCL_DEVTOOLSET"
  if [[ " $* " =~ " --linux32 " ]]; then
    echo "Building with linux32"
    linux32 scl enable $SCL_DEVTOOLSET "bash -c 'make clean-not-downloaded'"
    linux32 scl enable $SCL_DEVTOOLSET "bash -c 'PORTABLE=1 J=$J make -j$J rocksdbjavastatic'"
  else
    scl enable $SCL_DEVTOOLSET "bash -c 'make clean-not-downloaded'"
    scl enable $SCL_DEVTOOLSET "bash -c 'PORTABLE=1 J=$J make -j$J rocksdbjavastatic'"
  fi
else
  echo "No scl devtoolset found, falling back to system compiler"
  if [[ " $* " =~ " --linux32 " ]]; then
    echo "Building with linux32"
    linux32 make clean-not-downloaded
    PORTABLE=1 J=$J linux32 make -j$J rocksdbjavastatic
  else
    make clean-not-downloaded
    PORTABLE=1 J=$J make -j$J rocksdbjavastatic
  fi
fi

cp java/target-native/librocksdbjni-linux*.so /rocksdb-java-target

popd
