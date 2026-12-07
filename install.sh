#!/usr/bin/env bash
#
# tdmon installer — copies tdmon onto your PATH.
#
#   Installs to BOTH /usr/local/bin and /usr/sbin, because sudo's secure_path
#   often excludes /usr/local/bin (so `sudo tdmon` would otherwise fail).
#
#   Usage:  sudo ./install.sh        (install)
#           sudo ./install.sh -u     (uninstall)
#
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$SRC_DIR/tdmon"
TARGETS=(/usr/local/bin/tdmon /usr/sbin/tdmon)

if [[ $EUID -ne 0 ]]; then
  echo "Please run as root:  sudo $0 ${*:-}" >&2
  exit 1
fi

if [[ "${1:-}" == "-u" || "${1:-}" == "--uninstall" ]]; then
  for t in "${TARGETS[@]}"; do rm -f "$t" && echo "removed $t"; done
  rm -rf /usr/share/wordlists/tdmon && echo "removed /usr/share/wordlists/tdmon"
  echo "tdmon uninstalled."
  exit 0
fi

[[ -f "$SRC" ]] || { echo "Can't find tdmon next to this script ($SRC)." >&2; exit 1; }

for t in "${TARGETS[@]}"; do
  install -m 0755 "$SRC" "$t"
  echo "installed $t"
done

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
echo "Help:               tdmon --help"
