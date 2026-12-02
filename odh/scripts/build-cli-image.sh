#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
builder=()
if [[ -n "${DOCKER_BUILDER:-}" ]]; then
  builder=(--builder "${DOCKER_BUILDER}")
fi
platform=()
if [[ -n "${DOCKER_PLATFORM:-}" ]]; then
  platform=(--platform "${DOCKER_PLATFORM}")
fi

output=(--load --provenance=false)
if [[ "${DOCKER_PUSH:-}" == 1 ]]; then
  output=(--output type=image,push=true,oci-mediatypes=true,oci-artifact=true
    --provenance=mode=min --attest type=sbom)
fi

# CI stages the per-platform musl binary before invoking this script.
docker buildx build ${builder[@]+"${builder[@]}"} ${platform[@]+"${platform[@]}"} \
  --file deploy/docker/Dockerfile.cli --target cli \
  --tag "${IMAGE_REGISTRY:-openshell}/cli:${IMAGE_TAG:-dev}" \
  "${output[@]}" "$@" .
