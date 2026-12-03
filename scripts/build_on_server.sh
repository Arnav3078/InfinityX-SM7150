#!/usr/bin/env bash
set -euo pipefail

# One-shot build script for Project Infinity-X (Android 17) on ServerHive
# Usage: bash scripts/build_on_server.sh [userdebug|user] [skip_sync=0|1] [gapps=1|0]

BUILD_TYPE="${1:-userdebug}"
SKIP_SYNC="${2:-0}"
BUILD_GAPPS="${3:-${BUILD_GAPPS:-1}}"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AOSP_DIR="${AOSP_DIR:-$HOME/infinityx}"
CCACHE_DIR="${CCACHE_DIR:-$HOME/.ccache_infinityx}"
JOBS="${JOBS:-$(nproc)}"

echo "=== Server Environment ==="
ulimit -n 65536 2>/dev/null || ulimit -n 16384 2>/dev/null || true
uname -a
nproc
free -h
df -h "$HOME"

mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
if ! command -v repo >/dev/null 2>&1; then
    curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/.local/bin/repo"
    chmod a+x "$HOME/.local/bin/repo"
fi
if ! command -v arm-linux-gnueabi-gcc >/dev/null 2>&1 && command -v arm-none-eabi-gcc >/dev/null 2>&1; then
    for tool in /usr/bin/arm-none-eabi-*; do
        base="$(basename "$tool")"
        ln -sf "$tool" "$HOME/.local/bin/${base/arm-none-eabi-/arm-linux-gnueabi-}"
    done
fi

git config --global user.name "${GIT_USER_NAME:-InfinityX Builder}" >/dev/null 2>&1 || true
git config --global user.email "${GIT_USER_EMAIL:-builder@infinityx.local}" >/dev/null 2>&1 || true
git config --global color.ui false
git lfs install >/dev/null 2>&1 || true

mkdir -p "$AOSP_DIR"
cd "$AOSP_DIR"

if [ "$SKIP_SYNC" != "1" ]; then
    echo "=== Initializing & Syncing Project Infinity-X (17) + M51 manifest ==="
    repo init --depth=1 --no-repo-verify --git-lfs -u https://github.com/ProjectInfinity-X/manifest -b 17 -g default,-mips,-darwin,-notdefault
    mkdir -p .repo/local_manifests
    cp "$REPO_ROOT/local_manifests/m51.xml" .repo/local_manifests/m51.xml
    if command -v xmllint >/dev/null 2>&1; then
        xmllint --noout .repo/local_manifests/m51.xml
    fi

    export GIT_TERMINAL_PROMPT=0
    export GIT_HTTP_LOW_SPEED_LIMIT=1000
    export GIT_HTTP_LOW_SPEED_TIME=60
    repo sync -c --no-tags --no-clone-bundle --optimized-fetch --force-sync -j"$JOBS" || \
        repo sync -c --no-tags --no-clone-bundle --optimized-fetch --force-sync -j8
fi

echo "=== Copying device/samsung/m51 & applying M51 + A17 BPF patches ==="
rm -rf "$AOSP_DIR/device/samsung/m51"
cp -r "$REPO_ROOT/device/samsung/m51" "$AOSP_DIR/device/samsung/m51"
bash "$REPO_ROOT/scripts/apply_patches.sh" "$AOSP_DIR"

echo "=== Configuring ccache ==="
if command -v ccache >/dev/null 2>&1; then
    export USE_CCACHE=1
    export CCACHE_EXEC="$(command -v ccache)"
    export CCACHE_DIR="$CCACHE_DIR"
    mkdir -p "$CCACHE_DIR"
    ccache -M 50G
    ccache -s
fi

if [ "$BUILD_GAPPS" = "1" ]; then
    export WITH_GAPPS=true
    GAPPS_LABEL="GApps"
else
    export WITH_GAPPS=false
    GAPPS_LABEL="Vanilla"
fi

echo "=== Verifying Kati/Soong parsing (m nothing) ==="
set +u
source build/envsetup.sh
lunch "infinity_m51-${BUILD_TYPE}"
m nothing

echo "=== Building Project Infinity-X ($GAPPS_LABEL) for m51 ($BUILD_TYPE) ==="
mka bacon -j"$JOBS"

OUT_DIR="$AOSP_DIR/out/target/product/m51"
WEB_DIR="/var/www/html/${USER}/infinityx-m51"
if [ -d "/var/www/html/${USER}" ]; then
    mkdir -p "$WEB_DIR"
    for f in "$OUT_DIR"/Project_Infinity-X-*.zip "$OUT_DIR"/boot.img "$OUT_DIR"/dtbo.img; do
        [ -f "$f" ] && cp -f "$f" "$WEB_DIR/"
    done
    ls -lh "$WEB_DIR/"
fi

echo "=== BUILD COMPLETE ==="
ls -lh "$OUT_DIR"/Project_Infinity-X-*.zip "$OUT_DIR"/boot.img "$OUT_DIR"/dtbo.img 2>/dev/null || true
