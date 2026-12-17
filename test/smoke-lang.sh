#!/usr/bin/env bash
set -euo pipefail

# Standardized env vars injected automatically by verify.yml and release.yml:
#   EXPECTED_RUNTIME_VERSION  (set during release smoke-test from tag, optional during PR verify)
#   EXPECTED_VARIANT          (set from image.env VARIANTS, default "standard")

echo "==> Checking Blender binaries and helper wrappers..."
test -x /usr/local/bin/blender
test -x /usr/local/bin/blender-headless

BLENDER_VERSION_OUT="$(blender --version)"
echo "${BLENDER_VERSION_OUT}"
echo "${BLENDER_VERSION_OUT}" | grep -q "^Blender "

if [ -n "${EXPECTED_RUNTIME_VERSION:-}" ]; then
    echo "==> Verifying Blender version matches ${EXPECTED_RUNTIME_VERSION}..."
    echo "${BLENDER_VERSION_OUT}" | grep -q "^Blender ${EXPECTED_RUNTIME_VERSION}\b"
fi

echo "==> Checking system companion tools (ffmpeg, Pillow, NumPy)..."
ffmpeg -version | head -n 1
python3 -c "import PIL, numpy; print('system python ok:', PIL.__version__, numpy.__version__)"

echo "==> Checking Blender bundled Python (bpy)..."
blender --background --factory-startup --python-expr "import bpy, numpy; print('bpy ok:', bpy.app.version_string, 'numpy:', numpy.__version__)"

echo "==> Running headless Cycles CPU render smoke test via blender-headless..."
TMPDIR="$(mktemp -d)"
trap 'rm -rf "${TMPDIR}"' EXIT

cat <<'PYEOF' > "${TMPDIR}/render_smoke.py"
import os
import bpy

out_path = os.environ["SMOKE_RENDER_OUT"]

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 4
scene.render.resolution_x = 128
scene.render.resolution_y = 128
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = out_path

bpy.ops.mesh.primitive_cube_add(size=2.0, location=(0.0, 0.0, 0.0))
bpy.ops.object.light_add(type="POINT", location=(4.0, -4.0, 5.0))
bpy.ops.object.camera_add(location=(5.0, -5.0, 4.0), rotation=(1.1, 0.0, 0.785))
scene.camera = bpy.context.active_object

bpy.ops.render.render(write_still=True)
PYEOF

SMOKE_RENDER_OUT="${TMPDIR}/smoke.png" \
    blender-headless --background --factory-startup --python "${TMPDIR}/render_smoke.py"

test -s "${TMPDIR}/smoke.png"
python3 - "${TMPDIR}/smoke.png" <<'PYEOF'
import sys
from PIL import Image

img = Image.open(sys.argv[1])
w, h = img.size
assert (w, h) == (128, 128), f"unexpected render size: {(w, h)}"
print(f"Headless render verified: {w}x{h} {img.format} {img.mode}")
PYEOF

echo "Blender smoke checks passed (variant=${EXPECTED_VARIANT:-standard}, expected_version=${EXPECTED_RUNTIME_VERSION:-default})."
