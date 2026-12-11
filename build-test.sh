#!/bin/bash
# Build x64 test image
set -a
source .env
set +a
docker build -f Dockerfile \
  --build-arg NODE_VERSION="${TAG}" \
  --build-arg BUN_VERSION="${ARG1}" \
  --build-arg KIMICODE_VERSION="${ARG2}" \
  --build-arg HELPER_VERSION="${ARG3}" \
  -t "${IMG}:${TAG}-${ARG1}-test" .
