# devcontainer-template

[![Verify Image](https://github.com/hsz1273327/devcontainer-template/actions/workflows/verify.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-template/actions/workflows/verify.yml)
[![Release](https://github.com/hsz1273327/devcontainer-template/actions/workflows/release.yml/badge.svg)](https://github.com/hsz1273327/devcontainer-template/actions/workflows/release.yml)

**English** | [简体中文](#简体中文)

GitHub Template Repository for standardized, lightweight, reproducible multi-architecture (`linux/amd64`, `linux/arm64`) Dev Container base images designed for [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp), VS Code Dev Containers, and `devcontainer` CLI.

---

## Built-in Design Conventions

- **Zero-edit GitHub Actions workflows (`image.env`-driven)**: `.github/workflows/verify.yml` and `.github/workflows/release.yml` contain zero repo-specific hardcoding. They read `image.env` (`RUNTIME_BUILD_ARG`, `PLATFORMS`, `VARIANTS`, `DEFAULT_VARIANT`, `CACHE_TARGET`) and derive image names automatically from `${{ github.repository }}`. Derived repos never need to edit workflow files.
- **Non-root default user**: `dev` (`1000:1000`) with passwordless `sudo`, pre-chowned `/cache` and `/workspaces`, and global `git safe.directory '*'`.
- **Tool path isolation**: Language/dev binaries go into `/usr/local/bin` so mounting named cache volumes never shadows preinstalled tools.
- **No forge CLIs (`gh` / `tea`)**: Keep language Dev Containers focused on local coding, building, testing, and debugging; keep platform API tokens isolated in the control plane (`workspace-mcp`) or external MCP servers.
- **Configurable mirrors & zero hardcoded secrets**: Supports `BASE_REGISTRY`, `APT_MIRROR`, and runtime proxy forwarding (`remoteEnv`) with zero credentials baked into the image.
- **Two-layer smoke testing**: `test/smoke.sh` verifies common container invariants (UID, sudo, cache permissions, common CLIs, absence of `gh`/`tea`, `safe.directory`), and automatically invokes `test/smoke-lang.sh` with standardized `EXPECTED_RUNTIME_VERSION` and `EXPECTED_VARIANT` env vars.
- **Release-driven multi-arch & multi-variant publishing**: Publishing a GitHub Release tagged `<runtime><version>-v<semver>` (e.g. `go1.25-v0.1.0`, `node24-v0.1.0`, `godot4.7.2-v0.1.0`) runs smoke tests and publishes all variants in `image.env` (`VARIANTS`) to GHCR.

## How to Create a New `devcontainer-*` Repository

1. Click **Use this template → Create a new repository** on GitHub (e.g. `devcontainer-python` or `devcontainer-rust`).
2. Clone the new repo and run the helper script (or edit `image.env` directly — **no `.github/workflows/` edits needed**):

   ```bash
   bash scripts/init.sh --repo devcontainer-python --tag python3.13-v0.1.0 --runtime-arg PYTHON_VERSION --delete-self
   ```

3. Customize the 4 non-workflow files:
   - `image.env`: Set `RUNTIME_BUILD_ARG`, `PLATFORMS`, `VARIANTS` (e.g. `["standard"]` or `["standard","dotnet"]`), `DEFAULT_VARIANT`, and `CACHE_TARGET`.
   - `Dockerfile`: Swap the base image, add pinned language tools into `/usr/local/bin`, and define cache directories under `/cache`.
   - `test/smoke-lang.sh`: Add runtime version checks (reading `EXPECTED_RUNTIME_VERSION` / `EXPECTED_VARIANT`) and a minimal build/test smoke check.
   - `examples/devcontainer.json` & `README.md`: Update cache mounts, env vars, VS Code extensions, and docs.
4. Push to `main` to confirm `Verify Image` passes, then publish a GitHub Release to push multi-arch images to GHCR.

## Local Build & Smoke Test

```bash
# Standard build
docker build -t devcontainer-template:local .

# Build with registry & APT mirrors
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  -t devcontainer-template:local .

# Smoke test with an empty named cache volume
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-template:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

## Mirror Pull Examples

```bash
# Official GHCR
docker pull ghcr.io/hsz1273327/devcontainer-template:debian12-v0.1.0

# Mirror registries
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-template:debian12-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-template:debian12-v0.1.0
```

---

## 简体中文

面向 [`hsz1273327/workspace-mcp`](https://github.com/hsz1273327/workspace-mcp)、VS Code Dev Containers 与 `devcontainer` CLI 的多架构（`linux/amd64`、`linux/arm64`）Dev Container 基础镜像 GitHub 模板仓库。

### 内置工程约定

- **Workflow 零修改（`image.env` 驱动）**：`.github/workflows/verify.yml` 与 `.github/workflows/release.yml` 不包含任何仓库硬编码，自动读取根目录的 `image.env`（`RUNTIME_BUILD_ARG`、`PLATFORMS`、`VARIANTS`、`DEFAULT_VARIANT`、`CACHE_TARGET`）与 `${{ github.repository }}`。派生新仓库时完全不需要改动 `.github/workflows/`。
- **非 root 默认用户**：内置 `dev`（`1000:1000`）与免密 `sudo`，预置可写 `/cache` 与 `/workspaces` 目录以及全局 `git safe.directory '*'`。
- **工具路径隔离**：所有预装开发工具统一安装到 `/usr/local/bin`，避免挂载命名缓存卷时覆盖预装二进制。
- **不含平台 CLI（`gh` / `tea`）**：语言 Dev Container 专注本地编码、编译、测试与调试；代码托管平台 Token 与远端仓库操作统一收敛在控制面（`workspace-mcp`）或外部 MCP 中。
- **镜像源可配、零硬编码凭据**：构建期支持 `BASE_REGISTRY`、`APT_MIRROR`，运行期通过 `remoteEnv` 透传代理变量，镜像内不写入任何凭据。
- **两层冒烟测试**：`test/smoke.sh` 负责通用校验（UID、`sudo`、缓存目录可写、通用 CLI、不含 `gh`/`tea`、`safe.directory`），并自动向 `test/smoke-lang.sh` 注入统一的 `EXPECTED_RUNTIME_VERSION` 与 `EXPECTED_VARIANT`。
- **Release 驱动多架构与多变体发布**：发布标签格式为 `<runtime><version>-v<semver>`（如 `go1.25-v0.1.0`、`node24-v0.1.0`、`godot4.7.2-v0.1.0`）的 GitHub Release 后，自动按 `image.env` 中的 `VARIANTS` 并行验证并推送多架构镜像到 GHCR。

### 基于模板新建 `devcontainer-*` 仓库

1. 在 GitHub 点击 **Use this template → Create a new repository**（如 `devcontainer-python` 或 `devcontainer-rust`）。
2. 克隆新仓库并运行初始化脚本（**无需改动 `.github/workflows/`**）：

   ```bash
   bash scripts/init.sh --repo devcontainer-python --tag python3.13-v0.1.0 --runtime-arg PYTHON_VERSION --delete-self
   ```

3. 只需按目标语言定制以下 4 处普通文件：
   - `image.env`：配置 `RUNTIME_BUILD_ARG`、`PLATFORMS`、`VARIANTS`（单变体 `["standard"]`，多变体如 `["standard","dotnet"]`）、`DEFAULT_VARIANT` 与 `CACHE_TARGET`。
   - `Dockerfile`：替换基础镜像、将锁定版本的语言工具安装到 `/usr/local/bin`，并配置独立缓存目录。
   - `test/smoke-lang.sh`：读取 `EXPECTED_RUNTIME_VERSION` / `EXPECTED_VARIANT` 校验运行时版本与最小工程构建/测试。
   - `examples/devcontainer.json` 与 `README.md`：更新缓存挂载、环境变量、VS Code 推荐扩展与双语说明。
4. 推送到 `main` 确认 `Verify Image` 通过，再发布 GitHub Release 触发多架构镜像推送。

### 本地构建与冒烟测试

```bash
# 默认构建
docker build -t devcontainer-template:local .

# 使用镜像源构建
docker build \
  --build-arg BASE_REGISTRY=docker.m.daocloud.io/library \
  --build-arg APT_MIRROR=https://mirrors.tuna.tsinghua.edu.cn/debian \
  -t devcontainer-template:local .

# 挂载全新空命名卷运行冒烟测试
docker volume create smoke-cache
docker run --rm \
  -v "$PWD/test:/test:ro" \
  -v smoke-cache:/cache \
  devcontainer-template:local \
  bash /test/smoke.sh
docker volume rm -f smoke-cache
```

### 镜像拉取示例

```bash
# 官方 GHCR
docker pull ghcr.io/hsz1273327/devcontainer-template:debian12-v0.1.0

# 镜像源加速
docker pull ghcr.nju.edu.cn/hsz1273327/devcontainer-template:debian12-v0.1.0
docker pull ghcr.m.daocloud.io/hsz1273327/devcontainer-template:debian12-v0.1.0
```
