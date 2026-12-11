#!/bin/bash
# Build ARM64 test image
set -a
source .env
set +a
: "${ARG3:?ARG3 (helper version) is missing in .env}"
: "${HELPER_BASE_URL:?HELPER_BASE_URL (Gitea package URL) is missing in .env}"
: "${GITEA_USER:?GITEA_USER is missing in .env}"
: "${GITEA_PASS:?GITEA_PASS is missing in .env}"
export GITEA_CRED="${GITEA_USER}:${GITEA_PASS}"
docker buildx build --platform linux/arm64 -f Dockerfile.aarch64 \
  --build-arg NODE_VERSION="${TAG}" \
  --build-arg BUN_VERSION="${ARG1}" \
  --build-arg KIMICODE_VERSION="${ARG2}" \
  --build-arg HELPER_BASE_URL="${HELPER_BASE_URL}" \
  --build-arg HELPER_VERSION="${ARG3}" \
  --secret id=gitea_cred,env=GITEA_CRED \
  -t "${IMG}:${TAG}-${ARG1}-arm64-test" .