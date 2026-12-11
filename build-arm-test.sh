#!/bin/bash
# Build ARM64 test image
set -a
source .env
set +a
docker buildx build --platform linux/arm64 -f Dockerfile.aarch64 \
  --build-arg NODE_VERSION="${TAG}" \
  --build-arg BUN_VERSION="${ARG1}" \
  --build-arg KIMICODE_VERSION="${ARG2}" \
  --build-arg HELPER_VERSION="${ARG3}" \
  -t "${IMG}:${TAG}-${ARG1}-arm64-test" .
