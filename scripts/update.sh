#!/usr/bin/env bash
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

log()  { echo -e "  ${GREEN}✓${NC} $1"; }
warn() { echo -e "  ${YELLOW}!${NC} $1"; }
header() { echo -e "\n${BOLD}${CYAN}▸ $1${NC}"; echo -e "${DIM}  ─────────────────────────────${NC}"; }

failed=()

run_update() {
    local name="$1"
    shift

    if "$@"; then
        log "$name updated"
    else
        warn "$name update failed"
        failed+=("$name")
    fi
}

update_system_packages() {
    if [[ "$(uname)" == "Darwin" ]]; then
        brew update && brew upgrade
    else
        sudo apt-get update && sudo apt-get upgrade -y
    fi
}

header "System packages"
run_update "System packages" update_system_packages

header "Dotfiles"
run_update "Dotfiles" git -C "$HOME/dotfiles" pull --quiet

header "Neovim config"
run_update "init.lua" git -C "$HOME/repositories/init.lua" pull --quiet

header "Obsidian vault"
if [[ -d "$HOME/obsidian-vault" ]]; then
    run_update "Obsidian vault" git -C "$HOME/obsidian-vault" pull --quiet --rebase --autostash
else
    log "Obsidian vault not present, skipping"
fi

header "Neovim plugins"
run_update "Neovim plugins" nvim --headless -c 'Lazy sync' -c 'qa'

header "Oh My Zsh"
ZSH="$HOME/.oh-my-zsh" run_update "Oh My Zsh" zsh -c 'source "$ZSH/oh-my-zsh.sh" && omz update --unattended'

header "Agent CLIs"
if command -v claude &>/dev/null; then
    run_update "Claude CLI" claude update
else
    warn "Claude CLI not found, skipping"
fi

if command -v codex &>/dev/null; then
    run_update "Codex CLI" codex update
else
    warn "Codex CLI not found, skipping"
fi

header "npm global packages"
if command -v npm &>/dev/null; then
    run_update "npm packages" npm update -g
else
    warn "npm not found, skipping"
fi

echo ""
if [[ ${#failed[@]} -gt 0 ]]; then
    warn "Failed updates:"
    printf '    %s\n' "${failed[@]}"
    exit 1
fi
log "Everything up to date!"
