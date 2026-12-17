# devcontainer-blender

[![Verify Image](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/verify.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/verify.yml)
[![Release](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/release.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/release.yml)

**English** | [简体中文](README.zh-CN.md)

Lightweight, reproducible headless **Blender LTS** (`linux/amd64`) Dev Container base image for 3D modeling, Python scripting (`bpy`), procedural asset pipelines, and automated rendering. Built for [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp), VS Code Dev Containers, and `devcontainer` CLI.

## What's Included

- **Blender 5.2.6 LTS** installed at `/opt/blender` and symlinked to `/usr/local/bin/blender` (outside `/cache` so named volumes never shadow binaries).
- **`/usr/local/bin/blender-headless` wrapper**: Automatically uses `/dev/dri` hardware acceleration when a GPU render node is mounted, and transparently falls back to Mesa `llvmpipe` + `xvfb-run` (`1280x720x24`) on headless CPU-only hosts.
- **Graphics & media stack**: Mesa OpenGL / EGL / Vulkan (`libgl1`, `libgl1-mesa-dri`, `libglx-mesa0`, `libegl1`, `libegl-mesa0`, `libvulkan1`, `mesa-vulkan-drivers`), `xvfb`, `xauth`, `ffmpeg`, `fontconfig`, `fonts-dejavu-core`, and `fonts-noto-cjk`.
- **Python & CLI utilities**: System `python3`, `python3-pil` (Pillow), `python3-numpy`, `git`, `ripgrep` (`rg`), `fd`, `jq`, `curl`, `unzip`, `xz-utils`, and `openssh-client`.
- **Non-root `dev` user (`1000:1000`)**: Passwordless `sudo`, `video` and `render` group membership for GPU passthrough, writable `/cache` (`XDG_CACHE_HOME=/cache/xdg`, `BLENDER_USER_CACHE=/cache/blender`), and global `git safe.directory '*'`.
- **Zero forge CLIs (`gh` / `tea`)**: Keeps platform tokens isolated in the control plane (`workspace-mcp`) or external MCP servers.

## Usage

### Standard CPU / Headless Dev Container

Copy [`examples/devcontainer.json`](examples/devcontainer.json) into `.devcontainer/devcontainer.json`:

```bash
# Run a Blender Python script headlessly (auto-selects /dev/dri or Mesa llvmpipe + Xvfb)
blender-headless --background --factory-startup --python scripts/render.py
```

### Linux AMD GPU Passthrough (`/dev/dri`)

For Mesa OpenGL/Vulkan hardware acceleration on Linux hosts with AMD GPUs, start from [`examples/devcontainer.amd-gpu.json`](examples/devcontainer.amd-gpu.json), which adds `--device=/dev/dri`, `--group-add=video`, and `--group-add=render`. If your host's `/dev/dri/renderD128` group ID differs from the container's `render` GID, replace `--group-add=render` with the numeric host GID from `stat -c '%g' /dev/dri/renderD128`. If your host also supports ROCm/HIP compute, add `--device=/dev/kfd` to `runArgs`.

## Build Arguments

| Argument | Default | Description |
| --- | --- | --- |
| `BASE_REGISTRY` | `docker.io/library` | Container registry prefix for `debian:bookworm-slim` |
| `BLENDER_VERSION` | `5.2.6` | Official Blender Linux x64 version to install |
| `APT_MIRROR` | `""` | Optional Debian APT mirror host root (e.g. `https://mirrors.tuna.tsinghua.edu.cn`; trailing `/debian` is stripped automatically) |
| `BLENDER_MIRROR` | `https://download.blender.org/release` | Optional Blender release mirror (e.g. `https://mirrors.tuna.tsinghua.edu.cn/blender/release`) |
| `BLENDER_SHA256` | `""` | Optional SHA256 checksum to verify the downloaded Blender tarball |
| `VARIANT` | `standard` | Image variant tag recorded in `IMAGE_VARIANT` |

> **Platform note**: Official Blender Linux tarballs target `linux/amd64` only; `image.env` sets `PLATFORMS=linux/amd64`.

## Local Build & Smoke Test

```bash
# Standard build
docker build -t devcontainer-blender:local .

# Build with registry, APT, and Blender mirrors
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn \
  --build-arg BLENDER_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/blender/release \
  -t devcontainer-blender:local .

# Smoke test with an empty named cache volume (includes headless Cycles CPU and Workbench OpenGL/Mesa renders)
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-blender:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

## Image Tags & Mirror Pull Examples

Publishing a GitHub Release tagged `blender<version>-v<semver>` (for example `blender5.2.6-v0.1.0`) automatically builds, smoke-tests, and pushes `:blender5.2.6-v0.1.0`, `:blender5.2`, and `:latest` to GHCR.

```bash
# Official GHCR
docker pull ghcr.io/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0

# Mirror registries
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0
```
