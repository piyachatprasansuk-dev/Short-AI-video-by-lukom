#!/usr/bin/env bash
set -euo pipefail

# Idempotent, non-interactive cloud environment setup for Short-AI-video-by-lukom.
# Installs media/font CLI dependencies, Python audio/image packages, static server,
# and the 3 MIT animation-styles-kit repositories + shared Remotion/Three.js template.

BASHRC="${HOME}/.bashrc"
KIT_DIR="${HOME}/animation-styles-kit"

# 1. Ensure ~/.bashrc is sourced cleanly in non-interactive shells and exports Chrome/WebGL/Remotion vars.
touch "${BASHRC}"
sed -i '/case \$- in/,/esac/d' "${BASHRC}" 2>/dev/null || true

ENV_LINES=(
  'export CHROME=/usr/bin/google-chrome'
  'export MG_CHROME=/usr/bin/google-chrome'
  'export MG_GPU_ARGS="--use-gl=angle --use-angle=swiftshader --enable-unsafe-swiftshader --no-sandbox --disable-dev-shm-usage"'
  'export REMOTION_CHROME_EXECUTABLE=/usr/bin/google-chrome'
  'export REMOTION_TMP=/tmp/remotion-tmp'
)

for line in "${ENV_LINES[@]}"; do
  grep -qxF "${line}" "${BASHRC}" || echo "${line}" >> "${BASHRC}"
done

# 2. Install required system media & font packages (skip apt-get if all already installed).
APT_PACKAGES=(
  ffmpeg
  libsndfile1
  imagemagick
  fonts-noto-core
  fonts-thai-tlwg
  fonts-noto-cjk
  fonts-inter
  fonts-jetbrains-mono
  fonts-ibm-plex
  fonts-roboto
)

MISSING_APT=()
for pkg in "${APT_PACKAGES[@]}"; do
  if ! dpkg -s "${pkg}" >/dev/null 2>&1; then
    MISSING_APT+=("${pkg}")
  fi
done

if [ "${#MISSING_APT[@]}" -gt 0 ]; then
  sudo DEBIAN_FRONTEND=noninteractive apt-get update
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${MISSING_APT[@]}"
fi

# 3. Install required Python 3 audio & image packages (only invoke pip for missing distributions).
PY_PACKAGES=(
  numpy
  scipy
  soundfile
  soxr
  numba
  pedalboard
  pyloudnorm
  librosa
  matplotlib
  fonttools
  scikit-image
  opencv-python-headless
)

mapfile -t MISSING_PY < <(python3 - "${PY_PACKAGES[@]}" << 'PYEOF'
import importlib.metadata as md
import sys

for pkg in sys.argv[1:]:
    try:
        md.distribution(pkg)
    except md.PackageNotFoundError:
        print(pkg)
PYEOF
)

if [ "${#MISSING_PY[@]}" -gt 0 ]; then
  python3 -m pip install --no-input "${MISSING_PY[@]}"
fi

# 4. Install static web server `serve` globally if missing.
if ! command -v serve >/dev/null 2>&1; then
  npm install -g --no-audit --no-fund serve
fi

# 5. Idempotently clone and configure animation-styles-kit repositories & Remotion/Three.js template.
mkdir -p "${KIT_DIR}"

if [ ! -d "${KIT_DIR}/line-art-animation/.git" ]; then
  git clone --depth 1 https://github.com/JDhruv14/line-art-animation.git "${KIT_DIR}/line-art-animation"
fi
if [ ! -d "${KIT_DIR}/line-art-animation/node_modules" ]; then
  npm --prefix "${KIT_DIR}/line-art-animation" ci --no-audit --no-fund
fi

if [ ! -d "${KIT_DIR}/claude-animated-shorts/.git" ]; then
  git clone --depth 1 https://github.com/mromidev/claude-animated-shorts.git "${KIT_DIR}/claude-animated-shorts"
fi

if [ ! -d "${KIT_DIR}/mg-styles-15/.git" ]; then
  git clone --depth 1 https://github.com/Vincentwei1021/mg-styles-15.git "${KIT_DIR}/mg-styles-15"
fi
if [ ! -d "${KIT_DIR}/mg-styles-15/node_modules" ]; then
  npm --prefix "${KIT_DIR}/mg-styles-15" install --no-audit --no-fund
fi

REMOTION_DIR="${KIT_DIR}/remotion-3d-template"
mkdir -p "${REMOTION_DIR}"
if [ ! -f "${REMOTION_DIR}/package.json" ]; then
  cat > "${REMOTION_DIR}/package.json" << 'EOF'
{
  "name": "remotion-3d-template",
  "version": "1.0.0",
  "private": true,
  "description": "Shared Remotion + Three.js + React Three Fiber runtime for claude-animated-shorts on CPU-only Linux",
  "scripts": {
    "remotion": "remotion"
  },
  "dependencies": {
    "@react-three/fiber": "^9.8.2",
    "@react-three/postprocessing": "^3.2.2",
    "@remotion/bundler": "4.0.549",
    "@remotion/cli": "4.0.549",
    "@remotion/renderer": "4.0.549",
    "@remotion/three": "4.0.549",
    "postprocessing": "^6.36.0",
    "react": "^19.0.0",
    "react-dom": "^19.0.0",
    "remotion": "4.0.549",
    "three": "^0.186.1"
  },
  "devDependencies": {
    "@types/react": "^19.0.0",
    "@types/three": "^0.186.0",
    "typescript": "^5.9.3"
  }
}
EOF
fi
if [ ! -d "${REMOTION_DIR}/node_modules" ]; then
  npm --prefix "${REMOTION_DIR}" install --no-audit --no-fund
fi

# 6. Idempotently link installed skills into ~/.claude/skills and ~/.agents/skills.
mkdir -p "${HOME}/.claude/skills" "${HOME}/.agents/skills"
ln -sfn "${KIT_DIR}/claude-animated-shorts" "${HOME}/.claude/skills/cartoon-3d-short"
ln -sfn "${KIT_DIR}/claude-animated-shorts" "${HOME}/.agents/skills/cartoon-3d-short"
ln -sfn "${KIT_DIR}/line-art-animation/skills/line-art-animation" "${HOME}/.claude/skills/line-art-animation"
ln -sfn "${KIT_DIR}/line-art-animation/skills/line-art-animation" "${HOME}/.agents/skills/line-art-animation"
