#!/usr/bin/env bash
set -euo pipefail

# Standardized env vars injected automatically by verify.yml and release.yml:
#   EXPECTED_RUNTIME_VERSION  (set during release smoke-test from tag, optional during PR verify)
#   EXPECTED_VARIANT          (set from image.env VARIANTS, default "standard")
#
# TODO: Add language/runtime-specific checks here, for example:
# 1. Verify runtime version matches EXPECTED_RUNTIME_VERSION (if set)
# 2. Verify pinned dev tools exist in /usr/local/bin and respond to --version
# 3. Create a minimal project in mktemp -d and run build / test / lint checks

echo "Language-specific smoke hook executed (variant=${EXPECTED_VARIANT:-standard}, expected_version=${EXPECTED_RUNTIME_VERSION:-default})."
