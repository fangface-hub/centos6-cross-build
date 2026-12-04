#!/usr/bin/env bash
# rootless Podman（無ければ Docker）でツールチェーンをビルドし out/toolchain へ取り出す
set -euo pipefail
cd "$(dirname "$0")"

ENGINE="${ENGINE:-$(command -v podman || command -v docker)}"
IMAGE=centos6-cross-toolchain:local
PREFIX=/opt/x86_64-centos6-linux-gnu

mkdir -p out
"$ENGINE" build --tag "$IMAGE" --file Dockerfile .

rm -rf out/toolchain
"$ENGINE" run --rm --volume "$PWD/out":/out:Z "$IMAGE" \
  bash -c "set -eux; mkdir -p /out/toolchain; cp -a ${PREFIX}/. /out/toolchain/; chmod -R u+rwX,go+rX /out/toolchain"
