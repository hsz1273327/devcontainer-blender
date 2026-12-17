#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: ./scripts/init.sh --repo <repo-name> [--owner <github-owner>] [--tag <example-tag>] [--runtime-arg <arg>] [--delete-self]

Example:
  ./scripts/init.sh --repo devcontainer-python --tag python3.13-v0.1.0 --runtime-arg PYTHON_VERSION --delete-self
EOF
}

OWNER="hsz1273327"
REPO=""
EXAMPLE_TAG="debian12-v0.1.0"
RUNTIME_ARG=""
DELETE_SELF=0

while [ $# -gt 0 ]; do
    case "$1" in
        --owner)
            OWNER="${2:-}"
            shift 2
            ;;
        --repo)
            REPO="${2:-}"
            shift 2
            ;;
        --tag)
            EXAMPLE_TAG="${2:-}"
            shift 2
            ;;
        --runtime-arg)
            RUNTIME_ARG="${2:-}"
            shift 2
            ;;
        --delete-self)
            DELETE_SELF=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown argument: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [ -z "${REPO}" ]; then
    echo "ERROR: --repo is required." >&2
    usage >&2
    exit 1
fi

# Note: .github/workflows/*.yml are completely generic (driven by image.env and github.repository)
# and do not need to be modified.
TARGETS=(
    "Dockerfile"
    "README.md"
    "examples/devcontainer.json"
)

for file in "${TARGETS[@]}"; do
    if [ -f "${file}" ]; then
        sed -i.bak \
            -e "s|hsz1273327/devcontainer-template|${OWNER}/${REPO}|g" \
            -e "s|devcontainer-template|${REPO}|g" \
            -e "s|debian12-v0.1.0|${EXAMPLE_TAG}|g" \
            "${file}"
        rm -f "${file}.bak"
        echo "Updated ${file}"
    fi
done

if [ -n "${RUNTIME_ARG}" ] && [ -f "image.env" ]; then
    sed -i.bak "s|^RUNTIME_BUILD_ARG=.*|RUNTIME_BUILD_ARG=${RUNTIME_ARG}|" image.env
    rm -f image.env.bak
    echo "Updated image.env (RUNTIME_BUILD_ARG=${RUNTIME_ARG})"
fi

if [ "${DELETE_SELF}" -eq 1 ]; then
    rm -rf scripts
    echo "Removed scripts/ directory."
fi

echo "Initialization complete. No .github/workflows edits needed — customize image.env, Dockerfile, test/smoke-lang.sh, and examples/devcontainer.json."
