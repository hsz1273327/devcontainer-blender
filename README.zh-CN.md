# devcontainer-blender

[![Verify Image](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/verify.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/verify.yml)
[![Release](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/release.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-blender/actions/workflows/release.yml)

[English](README.md) | **简体中文**

轻量、可复现的无头 **Blender LTS**（`linux/amd64`）Dev Container 基础镜像，适用于 3D 建模、Python 脚本（`bpy`）、程序化资产管线与自动化渲染。面向 [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp)、VS Code Dev Containers 与 `devcontainer` CLI 构建。

## 镜像内置内容

- **Blender 5.2.6 LTS**：安装至 `/opt/blender` 并软链至 `/usr/local/bin/blender`（位于 `/cache` 之外，挂载命名缓存卷不会覆盖预装二进制）。
- **`/usr/local/bin/blender-headless` 封装脚本**：检测到已挂载 `/dev/dri` 渲染节点时自动使用硬件加速；在无 GPU 的无头宿主机上自动回退至 Mesa `llvmpipe` + `xvfb-run`（`1280x720x24`）。
- **图形与媒体依赖**：Mesa OpenGL / EGL / Vulkan（`libgl1`、`libgl1-mesa-dri`、`libglx-mesa0`、`libegl1`、`libegl-mesa0`、`libvulkan1`、`mesa-vulkan-drivers`）、`xvfb`、`xauth`、`ffmpeg`、`fontconfig`、`fonts-dejavu-core` 与 `fonts-noto-cjk`。
- **Python 与常用 CLI 工具**：系统 `python3`、`python3-pil`（Pillow）、`python3-numpy`、`git`、`ripgrep`（`rg`）、`fd`、`jq`、`curl`、`unzip`、`xz-utils`、`openssh-client`。
- **非 root 默认用户 `dev`（`1000:1000`）**：免密 `sudo`，加入 `video` 与 `render` 用户组以支持 GPU 透传，预置可写 `/cache`（`XDG_CACHE_HOME=/cache/xdg`、`BLENDER_USER_CACHE=/cache/blender`）以及全局 `git safe.directory '*'`。
- **不含平台 CLI（`gh` / `tea`）**：代码托管平台 Token 与远端仓库操作统一收敛在控制面（`workspace-mcp`）或外部 MCP 中。

## 使用方式

### 标准 CPU / 无头模式

将 [`examples/devcontainer.json`](examples/devcontainer.json) 复制为项目的 `.devcontainer/devcontainer.json`：

```bash
# 无头运行 Blender Python 脚本（自动选择 /dev/dri 或 Mesa llvmpipe + Xvfb）
blender-headless --background --factory-startup --python scripts/render.py
```

### Linux AMD GPU 透传（`/dev/dri`）

在配备 AMD GPU 的 Linux 宿主机上启用 Mesa OpenGL/Vulkan 硬件加速时，可参考 [`examples/devcontainer.amd-gpu.json`](examples/devcontainer.amd-gpu.json)（已配置 `--device=/dev/dri`、`--group-add=video`、`--group-add=render`）。若宿主机 `/dev/dri/renderD128` 的 GID 与容器内 `render` 组不一致，可将 `--group-add=render` 替换为宿主机数字 GID（通过 `stat -c '%g' /dev/dri/renderD128` 查询）。若宿主机同时支持 ROCm/HIP 计算，可在 `runArgs` 中追加 `--device=/dev/kfd`。

## 构建参数

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `BASE_REGISTRY` | `docker.io/library` | `debian:bookworm-slim` 基础镜像仓库前缀 |
| `BLENDER_VERSION` | `5.2.6` | 要安装的官方 Blender Linux x64 版本号 |
| `APT_MIRROR` | `""` | 可选 Debian APT 镜像根地址（如 `https://mirrors.tuna.tsinghua.edu.cn`；若带末尾 `/debian` 会自动归一化） |
| `BLENDER_MIRROR` | `https://download.blender.org/release` | 可选 Blender 发布镜像源（如 `https://mirrors.tuna.tsinghua.edu.cn/blender/release`） |
| `BLENDER_SHA256` | `""` | 可选 Blender 压缩包 SHA256 校验值 |
| `VARIANT` | `standard` | 写入 `IMAGE_VARIANT` 的镜像变体标识 |

> **平台说明**：官方 Blender Linux 压缩包仅提供 `linux/amd64` 架构，因此 `image.env` 中固定 `PLATFORMS=linux/amd64`。

## 本地构建与冒烟测试

```bash
# 默认构建
docker build -t devcontainer-blender:local .

# 使用镜像源构建
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn \
  --build-arg BLENDER_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/blender/release \
  -t devcontainer-blender:local .

# 挂载全新空命名卷运行冒烟测试（包含无头 Cycles CPU 与 Workbench OpenGL/Mesa 渲染验证）
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-blender:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

## 镜像标签与拉取示例

发布格式为 `blender<version>-v<semver>`（如 `blender5.2.6-v0.1.0`）的 GitHub Release 后，Workflow 将自动构建、冒烟验证并推送 `:blender5.2.6-v0.1.0`、`:blender5.2` 与 `:latest` 至 GHCR。

```bash
# 官方 GHCR
docker pull ghcr.io/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0

# 镜像源加速
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-blender:blender5.2.6-v0.1.0
```
