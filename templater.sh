#!/bin/sh

set -eu

TEMPLATE_URL="https://codeload.github.com/ToxicPine/bernays/tar.gz/HEAD"
MAX_SEARCH_DEPTH=5

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;36m'
NC='\033[0m'

info() { printf "${BLUE}[INFO]${NC}\t%s\n" "$1"; }
success() { printf "${GREEN}[OK]${NC}\t%s\n" "$1"; }
error() { printf "${RED}[ERROR]${NC}\t%s\n" "$1"; exit 1; }

do_enter() {
    depth=1
    while [ ! -f flake.nix ]; do
        if [ "${PWD}" = / ] || [ "${depth}" -ge "${MAX_SEARCH_DEPTH}" ]; then
            error "Project Not Found. Run 'bernays create PROJECT_NAME' To Create One."
        fi
        cd ..
        depth=$((depth + 1))
    done

    if ! grep -qF '[bernays]' flake.nix; then
        error "Invalid Project, Have You Changed The flake.nix Description?"
    fi

    # Older projects predate the project-local wrapper.
    if [ -x ./nix ]; then
        exec ./nix develop
    fi
    exec nix develop
}

create_project() (
    parent=$(dirname "$1")
    mkdir -p "${parent}"
    tmp=$(mktemp -d "${parent}/.bernays.XXXXXX")
    trap 'rm -rf "${tmp}"' EXIT
    curl --proto '=https' --tlsv1.2 -fsSL "${TEMPLATE_URL}" -o "${tmp}/template.tar.gz"
    mkdir "${tmp}/project"
    tar -xzf "${tmp}/template.tar.gz" --strip-components=1 -C "${tmp}/project"
    [ -x "${tmp}/project/nix" ] || error "The Bernays Template Is Missing ./nix."

    # Use Nix's Bash so macOS keeps Nixie's rootless environment for Git.
    (
        cd "${tmp}/project"
        ./nix shell --inputs-from path:. nixpkgs#git nixpkgs#bash --command bash -ec '
            export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
            git init -q
            git add -A
            git commit -q -m "Initial Commit"
        '
    )
    mv "${tmp}/project" "$1"
)

do_create() {
    target_dir="$1"
    [ -n "${target_dir}" ] || error "Usage: $0 create <folder_name>"
    case "${target_dir}" in
        /*) ;;
        *) target_dir="${PWD}/${target_dir}" ;;
    esac
    if [ -e "${target_dir}" ] || [ -L "${target_dir}" ]; then
        error "Cannot Create Project: '${target_dir}' Already Exists!"
    fi

    info "Creating New Project At ${target_dir}..."
    create_project "${target_dir}"
    success "Project Created!"
    cd "${target_dir}"
    exec ./nix develop
}

case "${1:-}" in
    create)
        do_create "${2:-}"
        ;;
    ""|develop)
        do_enter
        ;;
    *)
        echo "Usage:"
        echo "  $0              (Enter Bernays Development Shell)"
        echo "  $0 create <dir> (Create New Bernays Project)"
        echo "  $0 develop      (Enter Bernays Development Shell)"
        exit 1
        ;;
esac
