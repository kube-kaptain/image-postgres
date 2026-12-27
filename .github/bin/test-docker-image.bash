#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (c) 2025-2026 Kaptain contributors (Fred Cooke)
#
# test-docker-image.bash - postDockerTests hook: check each retagged image
# is the Postgres that KaptainPM.yaml names.
#
# The image of the platform this machine runs natively is run: the server
# and psql each say their version, and it has to be the one at the front of
# sourceTag.
#
# The other platform's image is not started: it would run under emulation.
# It is checked to be there, and to be for that platform.
#
# Inputs (environment variables):
#   DOCKER_IMAGE_FULL_URI - The image built, without its platform suffix
#   DOCKER_PLATFORM       - The platforms built, comma separated
#   IMAGE_BUILD_COMMAND   - podman or docker (default: docker)
#
# Required tools: yq 4.
#
set -euo pipefail

DOCKER_IMAGE_FULL_URI="${DOCKER_IMAGE_FULL_URI:?DOCKER_IMAGE_FULL_URI is required}"
DOCKER_PLATFORM="${DOCKER_PLATFORM:?DOCKER_PLATFORM is required}"
IMAGE_BUILD_COMMAND="${IMAGE_BUILD_COMMAND:-docker}"

case "$(uname -m)" in
  x86_64|amd64) native_platform="linux/amd64" ;;
  aarch64|arm64) native_platform="linux/arm64" ;;
  *) native_platform="" ;;
esac

fail() {
  echo "FAILED: $1" >&2
  exit 1
}

# What is retagged, so the test cannot fall out of step with it: the part of
# sourceTag before the first hyphen, 18.7 of 18.7-trixie@sha256:...
source_tag=$(yq '.spec.main.docker.retag.sourceTag' KaptainPM.yaml)
wanted="${source_tag%%-*}"
if [[ ! "${wanted}" =~ ^[0-9]+\.[0-9]+$ ]]; then
  fail "no Postgres version could be read from sourceTag in KaptainPM.yaml: ${source_tag}"
fi

IFS=',' read -ra platforms <<< "${DOCKER_PLATFORM}"
for platform in "${platforms[@]}"; do
  platform_suffix="${platform//\//-}"
  if [[ ${#platforms[@]} -gt 1 ]]; then
    test_image="${DOCKER_IMAGE_FULL_URI}-${platform_suffix}"
  else
    test_image="${DOCKER_IMAGE_FULL_URI}"
  fi
  echo "${platform}: ${test_image}"

  built_for=$("${IMAGE_BUILD_COMMAND}" image inspect --format '{{.Os}}/{{.Architecture}}' "${test_image}")
  if [[ "${built_for}" != "${platform}" ]]; then
    fail "${test_image} is for ${built_for}, and should be for ${platform}"
  fi

  if [[ "${platform}" != "${native_platform}" ]]; then
    echo "  for ${built_for}; not this machine's own platform, so not started"
    continue
  fi

  server=$("${IMAGE_BUILD_COMMAND}" run --rm --network none --entrypoint postgres "${test_image}" --version)
  if [[ "${server}" != *" ${wanted} "* && "${server}" != *" ${wanted}" ]]; then
    fail "the server says '${server}', and sourceTag names ${wanted}"
  fi
  client=$("${IMAGE_BUILD_COMMAND}" run --rm --network none --entrypoint psql "${test_image}" --version)
  if [[ "${client}" != *" ${wanted} "* && "${client}" != *" ${wanted}" ]]; then
    fail "psql says '${client}', and sourceTag names ${wanted}"
  fi
  echo "  for ${built_for}; the server and psql are both ${wanted}"
done

echo "Each image is Postgres ${wanted}, as sourceTag names"
