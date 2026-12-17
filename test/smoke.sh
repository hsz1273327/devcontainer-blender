#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SMOKE_CACHE_DIRS="${SMOKE_CACHE_DIRS:-/cache}"

echo "==> 1. Checking non-root identity, sudo, and cache directory permissions"
UID_ACTUAL="$(id -u)"
if [ "${UID_ACTUAL}" -ne 1000 ]; then
    echo "ERROR: Expected UID 1000, got ${UID_ACTUAL}" >&2
    exit 1
fi

sudo -n true

for dir in ${SMOKE_CACHE_DIRS}; do
    if [ ! -d "${dir}" ]; then
        echo "ERROR: Cache directory does not exist: ${dir}" >&2
        exit 1
    fi
    if [ ! -w "${dir}" ]; then
        echo "ERROR: Cache directory is not writable by $(whoami): ${dir}" >&2
        exit 1
    fi
    touch "${dir}/.smoke-write-test"
    rm -f "${dir}/.smoke-write-test"
done

echo "==> 2. Checking common CLI tools and absence of forge CLIs"
git --version
rg --version
fd --version
jq --version
curl --version | head -n 1

for forbidden in gh tea; do
    if command -v "${forbidden}" >/dev/null 2>&1; then
        echo "ERROR: Forge CLI '${forbidden}' must not be installed in this image" >&2
        exit 1
    fi
done

echo "==> 3. Checking /usr/local/bin path isolation"
FD_PATH="$(command -v fd)"
if [ "${FD_PATH}" != "/usr/local/bin/fd" ]; then
    echo "ERROR: Expected fd at /usr/local/bin/fd, got ${FD_PATH}" >&2
    exit 1
fi

echo "==> 4. Checking git safe.directory configuration"
if ! git config --global --get-all safe.directory | grep -Fxq '*'; then
    echo "ERROR: Expected global git safe.directory '*' to be configured" >&2
    exit 1
fi

if [ -f "${SCRIPT_DIR}/smoke-lang.sh" ]; then
    echo "==> 5. Running language-specific smoke checks (test/smoke-lang.sh)"
    bash "${SCRIPT_DIR}/smoke-lang.sh"
fi

echo "ALL SMOKE TESTS PASSED!"
