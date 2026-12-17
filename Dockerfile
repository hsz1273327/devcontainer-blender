# syntax=docker/dockerfile:1.7

ARG BASE_REGISTRY=docker.io/library
ARG RUNTIME_VERSION=12
ARG VARIANT=standard

# TODO: Replace the base image with your target language runtime image, e.g.:
#   - ${BASE_REGISTRY}/golang:${RUNTIME_VERSION}-bookworm
#   - ${BASE_REGISTRY}/node:${RUNTIME_VERSION}-bookworm-slim
#   - ${BASE_REGISTRY}/debian:bookworm-slim
FROM ${BASE_REGISTRY}/debian:bookworm-slim

LABEL org.opencontainers.image.source="https://github.com/hsz1273327/devcontainer-template" \
      org.opencontainers.image.description="Template for multi-arch Dev Container base images (VS Code & workspace-mcp)." \
      org.opencontainers.image.licenses="MIT"

ARG TARGETOS
ARG TARGETARCH
ARG VARIANT=standard
ARG APT_MIRROR=""
ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000

# Layer 1: Core system packages and search/CLI utilities
# Forge CLIs (gh, tea) are intentionally omitted so platform tokens stay in the control plane / MCP.
RUN set -eux; \
    if [ -n "${APT_MIRROR}" ]; then \
        if [ -f /etc/apt/sources.list.d/debian.sources ]; then \
            sed -i "s|http://deb.debian.org|${APT_MIRROR}|g; s|https://deb.debian.org|${APT_MIRROR}|g" /etc/apt/sources.list.d/debian.sources; \
        elif [ -f /etc/apt/sources.list ]; then \
            sed -i "s|http://deb.debian.org|${APT_MIRROR}|g; s|https://deb.debian.org|${APT_MIRROR}|g" /etc/apt/sources.list; \
        fi; \
    fi; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        fd-find \
        git \
        jq \
        openssh-client \
        ripgrep \
        sudo \
        unzip; \
    ln -sf /usr/bin/fdfind /usr/local/bin/fd; \
    rm -rf /var/lib/apt/lists/*

# Layer 2: Language-specific tools (install binaries into /usr/local/bin)
# TODO: Install pinned language developer tools here. Keep binaries in /usr/local/bin
# so mounting cache volumes never shadows preinstalled tools.
# Always use ${TARGETOS} / ${TARGETARCH} for multi-arch downloads.

# Layer 3: Non-root user, writable cache directories, and git safe.directory
# TODO: Add language-specific cache ENV vars and directories under /cache if needed.
ENV IMAGE_VARIANT=${VARIANT} \
    CACHE_DIR=/cache \
    PATH=/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    groupadd --gid "${USER_GID}" "${USERNAME}"; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" -m -s /bin/bash "${USERNAME}"; \
    echo "${USERNAME} ALL=(root) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p /cache /workspaces; \
    chown -R "${USER_UID}:${USER_GID}" /cache /workspaces

USER ${USERNAME}

RUN git config --global --add safe.directory '*'

WORKDIR /workspaces

CMD ["bash"]
