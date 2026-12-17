# syntax=docker/dockerfile:1.7

ARG BASE_REGISTRY=docker.io/library
ARG BLENDER_VERSION=5.2.6
ARG VARIANT=standard

FROM ${BASE_REGISTRY}/debian:bookworm-slim

LABEL org.opencontainers.image.source="https://github.com/hsz1273327/devcontainer-blender" \
      org.opencontainers.image.description="Headless Blender Dev Container base image for 3D modeling, Python scripting (bpy), and automated rendering (VS Code & workspace-mcp)." \
      org.opencontainers.image.licenses="MIT"

ARG TARGETOS
ARG TARGETARCH
ARG BLENDER_VERSION=5.2.6
ARG VARIANT=standard
ARG APT_MIRROR=""
ARG BLENDER_MIRROR="https://download.blender.org/release"
ARG BLENDER_SHA256=""
ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000

# Layer 1: Core system packages, headless Mesa/Vulkan/Xvfb stack, and companion tools
# Forge CLIs (gh, tea) are intentionally omitted so platform tokens stay in the control plane / MCP.
RUN set -eux; \
    if [ -n "${APT_MIRROR}" ]; then \
        APT_BASE="${APT_MIRROR%/}"; \
        APT_BASE="${APT_BASE%/debian}"; \
        if [ -f /etc/apt/sources.list.d/debian.sources ]; then \
            sed -i "s|http://deb.debian.org|${APT_BASE}|g; s|https://deb.debian.org|${APT_BASE}|g" /etc/apt/sources.list.d/debian.sources; \
        elif [ -f /etc/apt/sources.list ]; then \
            sed -i "s|http://deb.debian.org|${APT_BASE}|g; s|https://deb.debian.org|${APT_BASE}|g" /etc/apt/sources.list; \
        fi; \
    fi; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        fd-find \
        ffmpeg \
        fontconfig \
        fonts-dejavu-core \
        fonts-noto-cjk \
        git \
        jq \
        libasound2 \
        libdbus-1-3 \
        libegl1 \
        libegl-mesa0 \
        libgl1 \
        libgl1-mesa-dri \
        libglx-mesa0 \
        libgomp1 \
        libice6 \
        libpulse0 \
        libsm6 \
        libvulkan1 \
        libx11-6 \
        libxfixes3 \
        libxi6 \
        libxkbcommon0 \
        libxrender1 \
        libxxf86vm1 \
        mesa-vulkan-drivers \
        openssh-client \
        python3 \
        python3-numpy \
        python3-pil \
        ripgrep \
        sudo \
        unzip \
        xauth \
        xvfb \
        xz-utils; \
    ln -sf /usr/bin/fdfind /usr/local/bin/fd; \
    rm -rf /var/lib/apt/lists/*

# Layer 2: Headless Blender LTS runtime and /usr/local/bin helper wrapper
# Keep binaries in /usr/local/bin and /opt/blender so mounting cache volumes never shadows them.
RUN set -eux; \
    ARCH="${TARGETARCH:-amd64}"; \
    if [ "${ARCH}" != "amd64" ]; then \
        echo "ERROR: Official Blender Linux tarballs only support linux/amd64 (got: ${ARCH})." >&2; \
        exit 1; \
    fi; \
    BLENDER_MINOR="$(printf '%s' "${BLENDER_VERSION}" | cut -d. -f1,2)"; \
    BLENDER_URL="${BLENDER_MIRROR%/}/Blender${BLENDER_MINOR}/blender-${BLENDER_VERSION}-linux-x64.tar.xz"; \
    mkdir -p /opt/blender; \
    curl -fsSL --retry 3 --retry-delay 2 -o /tmp/blender.tar.xz "${BLENDER_URL}"; \
    if [ -n "${BLENDER_SHA256}" ]; then \
        printf '%s  %s\n' "${BLENDER_SHA256}" /tmp/blender.tar.xz | sha256sum -c -; \
    fi; \
    tar -xJf /tmp/blender.tar.xz --strip-components=1 -C /opt/blender; \
    rm -f /tmp/blender.tar.xz; \
    ln -sf /opt/blender/blender /usr/local/bin/blender; \
    blender --version

COPY --chmod=0755 bin/blender-headless /usr/local/bin/blender-headless

# Layer 3: Non-root user, GPU groups, writable cache directories, and git safe.directory
ENV IMAGE_VARIANT=${VARIANT} \
    CACHE_DIR=/cache \
    XDG_CACHE_HOME=/cache/xdg \
    BLENDER_USER_CACHE=/cache/blender \
    PATH=/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

RUN set -eux; \
    groupadd --gid "${USER_GID}" "${USERNAME}"; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" -m -s /bin/bash "${USERNAME}"; \
    getent group video >/dev/null || groupadd --system video; \
    getent group render >/dev/null || groupadd --system render; \
    usermod -aG video,render "${USERNAME}"; \
    echo "${USERNAME} ALL=(root) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p /cache/xdg /cache/blender /workspaces; \
    chown -R "${USER_UID}:${USER_GID}" /cache /workspaces

USER ${USERNAME}

RUN git config --global --add safe.directory '*'

WORKDIR /workspaces

CMD ["bash"]
