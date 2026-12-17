#!/bin/sh

set -eu

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;36m'
NC='\033[0m'

info() { printf "${BLUE}[INFO]${NC}\t%s\n" "$1"; }
success() { printf "${GREEN}[OK]${NC}\t%s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC}\t%s\n" "$1"; }
error() { printf "${RED}[ERROR]${NC}\t%s\n" "$1" >&2; exit 1; }

pick_install_dir() {
  for dir in "${HOME}/.local/bin" "${HOME}/bin" "${HOME}/.bin"; do
    case ":${PATH}:" in
      *":${dir}:"*)
        if mkdir -p "${dir}" 2>/dev/null && [ -w "${dir}" ]; then
          printf '%s\n' "${dir}"
          return
        fi
        ;;
      *) continue ;;
    esac
  done

  # Split PATH only on colons, without expanding wildcards in directory names.
  set -f
  IFS=:
  for dir in ${PATH}; do
    if [ -d "${dir}" ] && [ -w "${dir}" ]; then
      printf '%s\n' "${dir}"
      return
    fi
  done

  for dir in "${HOME}/.local/bin" "${HOME}/bin" "${HOME}/.bin"; do
    if mkdir -p "${dir}" 2>/dev/null && [ -w "${dir}" ]; then
      printf '%s\n' "${dir}"
      return
    fi
  done
  error "Could Not Find A Writable Install Directory For Bernays."
}

info "Installing Bernays..."
install_dir=$(pick_install_dir)
tmp="$(mktemp "${install_dir}/.bernays.XXXXXX")"
trap 'rm -f "${tmp}"' EXIT

cat > "${tmp}" <<'__BERNAYS_SCRIPT__'
__BERNAYS_SCRIPT__

[ -s "${tmp}" ] || error "Missing Bernays CLI. Use installer.sh From The Release."
chmod 755 "${tmp}"
mv "${tmp}" "${install_dir}/bernays"
success "Installed Bernays!"

case ":${PATH}:" in
  *":${install_dir}:"*) ;;
  *)
    warn "Install Directory Is Not On PATH: ${install_dir}"
    warn "Add It For This Session:"
    warn "  export PATH=\"${install_dir}:\$PATH\""
    warn "Add It Permanently By Editing Your Shell Profile (e.g. ~/.profile, ~/.bashrc, ~/.zshrc)."
    ;;
esac
