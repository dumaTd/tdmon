#!/usr/bin/env bash
#
# tdmon installer — links tdmon onto your PATH.
#
#   Installs to BOTH /usr/local/bin and /usr/sbin, because sudo's secure_path
#   often excludes /usr/local/bin (so `sudo tdmon` would otherwise fail).
#   Both entries are symlinks to the repo's tdmon, so installed copies can never
#   drift from the source tree.
#
#   Usage:  sudo ./install.sh        (install)
#           sudo ./install.sh -u     (uninstall)
#
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$SRC_DIR/tdmon"
TARGETS=(/usr/local/bin/tdmon /usr/sbin/tdmon)
VERSION_DIR="/usr/share/tdmon"

TDMON_VERSION="1.0"
if command -v git >/dev/null 2>&1 && git -C "$SRC_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  N="$(git -C "$SRC_DIR" rev-list --count HEAD 2>/dev/null || true)"
  [[ "$N" =~ ^[0-9]+$ ]] && TDMON_VERSION="1.${N}"
fi

if [[ $EUID -ne 0 ]]; then
  echo "Please run as root:  sudo $0 ${*:-}" >&2
  exit 1
fi

if [[ "${1:-}" == "-u" || "${1:-}" == "--uninstall" ]]; then
  for t in "${TARGETS[@]}"; do rm -f "$t" && echo "removed $t"; done
  rm -rf /usr/share/wordlists/tdmon && echo "removed /usr/share/wordlists/tdmon"
  rm -rf "$VERSION_DIR" && echo "removed $VERSION_DIR"
  echo "tdmon uninstalled."
  exit 0
fi

[[ -f "$SRC" ]] || { echo "Can't find tdmon next to this script ($SRC)." >&2; exit 1; }

for t in "${TARGETS[@]}"; do
  rm -f "$t" 2>/dev/null || true
  ln -sfn "$SRC" "$t"
  echo "linked $t -> $SRC"
done

install -d "$VERSION_DIR"
printf '%s\n' "$TDMON_VERSION" > "$VERSION_DIR/VERSION"
echo "stamped tdmon v${TDMON_VERSION} -> $VERSION_DIR/VERSION"

# Bundle the wordlists into /usr/share/wordlists/tdmon/ so tdmon finds them.
WLSRC="$SRC_DIR/wordlists"
WLDST="/usr/share/wordlists/tdmon"
if [[ -d "$WLSRC" ]]; then
  install -d "$WLDST"
  for w in "$WLSRC"/*.txt; do
    [[ -e "$w" ]] || continue
    install -m 0644 "$w" "$WLDST/"
    echo "installed wordlist $(basename "$w") -> $WLDST/"
  done
fi

echo
echo "Done. Run it with:  sudo tdmon"
echo "Version:            tdmon v${TDMON_VERSION}"
echo "Help:               tdmon --help"
