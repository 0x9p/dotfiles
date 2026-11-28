#!/usr/bin/env bash
# Sets up this machine from the repository. Safe to run again at any time.
#
#   ./install.sh            run every step, in the order below
#   ./install.sh links      symlink the configs into place
#   ./install.sh packages   install Homebrew packages, the font and the mise tools
#   ./install.sh nvim       install Neovim plugins, syntax parsers and language tools
#
# Works on Intel and Apple Silicon Macs.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# "path inside this repository : where the program expects it".
# To manage another program, add its directory to the repository and one line here.
LINKS=(
  "nvim:$HOME/.config/nvim"
  "ghostty:$HOME/.config/ghostty"
  "mise/config.toml:$HOME/.config/mise/config.toml"
  "starship/starship.toml:$HOME/.config/starship.toml"
  "zsh/zshrc:$HOME/.zshrc"
)

say() { printf '\n\033[1m==> %s\033[0m\n' "$*"; }

# Homebrew lives in /opt/homebrew on Apple Silicon and /usr/local on Intel.
load_brew() {
  local candidate
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$candidate" ]; then
      eval "$("$candidate" shellenv)"
      return
    fi
  done
  echo "Homebrew is not installed. Install it from https://brew.sh and run this script again." >&2
  exit 1
}

# Points $2 at $1. Whatever was at $2 before is moved to a timestamped backup, never deleted.
link() {
  local source="$DOTFILES/$1" target="$2"
  if [ "$(readlink "$target" 2>/dev/null || true)" = "$source" ]; then
    echo "ok       $target"
    return
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    local backup
    backup="$target.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$target" "$backup"
    echo "backup   $target -> $backup"
  fi
  mkdir -p "$(dirname "$target")"
  ln -s "$source" "$target"
  echo "linked   $target -> $source"
}

install_links() {
  say "Linking configs"
  local entry
  for entry in "${LINKS[@]}"; do
    link "${entry%%:*}" "${entry#*:}"
  done
}

install_packages() {
  say "Installing Homebrew packages"
  brew bundle --file "$DOTFILES/Brewfile"

  if find "$HOME/Library/Fonts" /Library/Fonts -iname 'JetBrainsMonoNerdFont*' 2>/dev/null | grep -q .; then
    echo "JetBrainsMono Nerd Font is already installed."
  else
    say "Installing JetBrainsMono Nerd Font"
    brew install --cask font-jetbrains-mono-nerd-font
  fi

  say "Installing command-line tools with mise"
  # Reads the tool list from the repository directly, so it works before the links exist.
  MISE_GLOBAL_CONFIG_FILE="$DOTFILES/mise/config.toml" mise install
}

install_nvim() {
  say "Installing Neovim plugins, syntax parsers and language tools (takes a minute or two)"
  # `mise exec` puts Neovim, node and go on PATH; the language tools are installed with them.
  MISE_GLOBAL_CONFIG_FILE="$DOTFILES/mise/config.toml" \
    mise exec -- nvim --headless "+lua require('config.languages').install()" +qa
  echo
}

load_brew
case "${1:-all}" in
  links)    install_links ;;
  packages) install_packages ;;
  nvim)     install_nvim ;;
  all)      install_links; install_packages; install_nvim ;;
  *)        echo "Unknown step: $1 (expected links, packages, nvim or nothing)" >&2; exit 1 ;;
esac

say "Done. Open a new terminal window to pick up the shell changes."
