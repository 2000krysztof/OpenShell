#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
upstream="${root}/e2e/rust"
# Keep the same depth as the upstream crate so path dependencies resolve.
workspace="$(mktemp -d "${root}/e2e/.odh-cargo.XXXXXXXX")"
trap 'rm -rf -- "${workspace}"' EXIT

ln -s "${upstream}/src" "${upstream}/tests" "${workspace}/"
cp "${upstream}/Cargo.lock" "${workspace}/"
awk '
  /^\[features\]$/ {
    features++
    print
    print "e2e-odh = [\"e2e-kubernetes\", \"e2e-kubernetes-workspace-managed\"]"
    next
  }
  { print }
  END { if (features != 1) exit 1 }
' "${upstream}/Cargo.toml" > "${workspace}/Cargo.toml"
cat >> "${workspace}/Cargo.toml" <<'MANIFEST'

[[test]]
name = "odh"
path = "tests/odh/suite.rs"
required-features = ["e2e-odh"]
MANIFEST

args=()
while [[ $# -gt 0 && "$1" != -- ]]; do
  args+=("$1")
  shift
done

cd "${root}"
CARGO_TARGET_DIR="${upstream}/target" cargo "${args[@]}" --manifest-path "${workspace}/Cargo.toml" \
  --locked --features e2e-odh "$@" &
cargo_pid=$!
stop_cargo() {
  trap '' INT TERM
  kill -TERM "${cargo_pid}" 2>/dev/null || true
  wait "${cargo_pid}" || true
  exit "$1"
}
trap 'stop_cargo 130' INT
trap 'stop_cargo 143' TERM
wait "${cargo_pid}"
