# Only what Homebrew is the right tool for: apps and packages that need no compiling.
# Command-line tools (Neovim included) are in mise/config.toml instead, because mise downloads
# prebuilt binaries for both Intel and Apple Silicon, while Homebrew no longer does for Intel.

brew "mise"                     # installs and switches versions of every tool in mise/config.toml
brew "zsh-autosuggestions"      # greyed-out suggestion from history, accept with →
brew "zsh-syntax-highlighting"  # colors the command line as you type

cask "ghostty"                  # terminal
# The JetBrainsMono Nerd Font is installed by install.sh only when it is missing,
# because the cask refuses to install over a manually installed copy.
