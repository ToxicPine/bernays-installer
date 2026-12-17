#!/bin/sh

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;36m'
NC='\033[0m'

info() { printf "${BLUE}[INFO]${NC}\t%s\n" "$1"; }
success() { printf "${GREEN}[OK]${NC}\t%s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC}\t%s\n" "$1"; }
error() { printf "${RED}[ERROR]${NC}\t%s\n" "$1"; exit 1; }

is_in_path() {
  case ":$PATH:" in
    *":$1:"*) return 0 ;;
    *) return 1 ;;
  esac
}

ensure_dir() {
  [ -d "$1" ] || mkdir -p "$1" 2>/dev/null || true
}

pick_install_dir() {
  for d in "$HOME/.local/bin" "$HOME/bin" "$HOME/.bin"; do
    [ -n "$d" ] || continue
    if is_in_path "$d"; then
      ensure_dir "$d"
      if [ -d "$d" ] && [ -w "$d" ]; then
        echo "$d"
        return 0
      fi
    fi
  done

  oldIFS=$IFS
  IFS=:
  for d in $PATH; do
    [ -n "$d" ] || continue
    if [ -d "$d" ] && [ -w "$d" ]; then
      IFS=$oldIFS
      echo "$d"
      return 0
    fi
  done
  IFS=$oldIFS

  for d in "$HOME/.local/bin" "$HOME/bin" "$HOME/.bin"; do
    [ -n "$d" ] || continue
    ensure_dir "$d"
    if [ -d "$d" ] && [ -w "$d" ]; then
      echo "$d"
      return 0
    fi
  done

  if [ -d /usr/local/bin ] && [ -w /usr/local/bin ]; then
    echo /usr/local/bin
    return 0
  fi

  return 1
}

info "Installing Bernays..."
install_dir="$(pick_install_dir)" || error "Could Not Find A Writable Install Directory For Bernays."
tmp="$(mktemp "$install_dir/.bernays.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

cat > "$tmp" <<'__BERNAYS_SCRIPT__'
__BERNAYS_SCRIPT__

[ -s "$tmp" ] || error "Missing Bernays CLI. Use installer.sh From The Release."
chmod 755 "$tmp"
mv "$tmp" "$install_dir/bernays"
success "Installed Bernays!"

if ! is_in_path "$install_dir"; then
  warn "Install Directory Is Not On PATH: $install_dir"
  warn "Add It For This Session:"
  warn "  export PATH=\"$install_dir:\$PATH\""
  warn "Add It Permanently By Editing Your Shell Profile (e.g. ~/.profile, ~/.bashrc, ~/.zshrc)."
fi
