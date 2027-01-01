#!/usr/bin/env bash
# Rebuild Hyprland plugins against the installed Hyprland headers (no hyprpm).
# Run after every Hyprland update, then log out and back in to load the new builds.
set -euo pipefail

OUT="$HOME/.local/share/hypr-plugins"
SRC="$(mktemp -d)"
trap 'rm -rf "$SRC"' EXIT
mkdir -p "$OUT"

# Never overwrite a loaded .so in place: Hyprland has it mmapped, and rewriting the same
# file under it crashes the session. Write a new file and rename it over the old one; the
# running Hyprland keeps the old copy until it restarts.
install_so() {
  install -m755 "$1" "$OUT/.$(basename "$1").new"
  mv -f "$OUT/.$(basename "$1").new" "$OUT/$(basename "$1")"
}

# Hyprland version -> hyprglass branch (hyprland-X.Y), falling back to main.
VER="$(pkg-config --modversion hyprland | cut -d. -f1,2)"
echo "Hyprland $VER"

echo "== hyprbars =="
git clone -q --depth 1 -b "v$VER.0" https://github.com/hyprwm/hyprland-plugins "$SRC/hp" \
  || git clone -q --depth 1 https://github.com/hyprwm/hyprland-plugins "$SRC/hp"
# Local fixes on top of the tagged source; skipped if upstream already contains them.
for p in "$(dirname "$(readlink -f "$0")")"/patches/hyprbars-*.patch; do
  [ -e "$p" ] || continue
  if git -C "$SRC/hp" apply --check "$p" 2>/dev/null; then
    git -C "$SRC/hp" apply "$p" && echo "applied $(basename "$p")"
  elif git -C "$SRC/hp" apply --reverse --check "$p" 2>/dev/null; then
    echo "skipped $(basename "$p") (already upstream)"
  else
    echo "patch $(basename "$p") does not apply, check it" >&2; exit 1
  fi
done
make -C "$SRC/hp/hyprbars" -j"$(nproc)"
install_so "$SRC/hp/hyprbars/hyprbars.so"

echo "== dynamic-cursors =="
git clone -q https://github.com/VirtCode/hypr-dynamic-cursors "$SRC/dc"
# main follows unreleased Hyprland, so use the commit its hyprpm.toml pins for this release.
HL_COMMIT="$(sed -n 's/^#define GIT_COMMIT_HASH *"\([0-9a-f]*\)".*/\1/p' /usr/include/hyprland/src/version.h)"
PIN="$(sed -n "s/^ *\[\"${HL_COMMIT:-none}\", *\"\([0-9a-f]*\)\"\].*/\1/p" "$SRC/dc/hyprpm.toml")"
if [ -n "$PIN" ]; then
  git -C "$SRC/dc" checkout -q "$PIN" && echo "using pinned commit ${PIN:0:7}"
else
  echo "no pin for Hyprland ${HL_COMMIT:-unknown}, building main" >&2
fi
make -C "$SRC/dc" all -j"$(nproc)"
install_so "$SRC/dc/out/dynamic-cursors.so"

#echo "== hyprglass =="
#git clone -q --depth 1 -b "hyprland-$VER" https://github.com/hyprnux/hyprglass "$SRC/hg" \
#  || git clone -q --depth 1 https://github.com/hyprnux/hyprglass "$SRC/hg"
#make -C "$SRC/hg" -j"$(nproc)"
#install_so "$SRC/hg/hyprglass.so"

echo "Done: $OUT"
