#!/bin/bash

# ═══════════════════════════════════════════════════════════════════════════════
# macOS Dev Machine Setup Script
# Covers: Homebrew, zsh, docker, mise, fonts, macOS settings, apps
# ═══════════════════════════════════════════════════════════════════════════════

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║      macOS Dev Machine Setup             ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ─── Helper ──────────────────────────────────────────────────────────────────
log() { echo -e "\n\033[1;34m▶ $1\033[0m"; }
ok()  { echo -e "\033[1;32m✔ $1\033[0m"; }

# ─── 1. Xcode Command Line Tools ─────────────────────────────────────────────
log "Installing Xcode Command Line Tools..."
xcode-select --install 2>/dev/null || true
ok "Xcode CLI tools ready"

# ─── 2. Homebrew ─────────────────────────────────────────────────────────────
log "Installing Homebrew..."
if ! command -v brew &>/dev/null; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # Add brew to PATH for Apple Silicon
    if [[ -f /opt/homebrew/bin/brew ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
        echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    fi
else
    brew update
fi
ok "Homebrew installed"

# ─── 3. Oh My Zsh ────────────────────────────────────────────────────────────
log "Installing Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# Install plugins
git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions 2>/dev/null || true
git clone https://github.com/zsh-users/zsh-syntax-highlighting ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-syntax-highlighting 2>/dev/null || true

ok "Oh My Zsh installed"

# ─── 4. Zshrc Config ─────────────────────────────────────────────────────────
log "Configuring .zshrc..."

cat > ~/.zshrc << 'EOF'
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="agnoster"

plugins=(git docker zsh-autosuggestions zsh-syntax-highlighting)

source $ZSH/oh-my-zsh.sh

# ─── Hide user@host unless SSH ───────────────────────────────────────────────
prompt_context() {
  if [[ -n "$SSH_CLIENT" ]]; then
    prompt_segment black default "%(!.%{%F{yellow}%}.)%n@%m"
  fi
}

# ─── Homebrew ────────────────────────────────────────────────────────────────
if [[ -f /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# ─── History ─────────────────────────────────────────────────────────────────
HISTSIZE=10000
HISTFILESIZE=10000

# ─── Navigation ──────────────────────────────────────────────────────────────
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

function cd() { builtin cd "$@" && ls }
function mkcd() { mkdir -p "$1" && cd "$1" }
function extract() {
  case $1 in
    *.tar.gz)  tar -xzf $1  ;;
    *.tar.bz2) tar -xjf $1  ;;
    *.zip)     unzip $1     ;;
    *.gz)      gunzip $1    ;;
    *.rar)     unrar x $1   ;;
    *)         echo "unknown format" ;;
  esac
}

# ─── General ─────────────────────────────────────────────────────────────────
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias grep='grep --color=auto'
alias reload='source ~/.zshrc'
alias zshconfig='zed ~/.zshrc'

# ─── Git ─────────────────────────────────────────────────────────────────────
alias gs='git status'
alias ga='git add .'
alias gc='git commit -m'
alias gp='git push'
alias gl='git log --oneline --graph --decorate'
alias gco='git checkout'
alias gcb='git checkout -b'

# ─── Docker ──────────────────────────────────────────────────────────────────
alias dc='docker compose'
alias dcu='docker compose up'
alias dcd='docker compose down'
alias dcl='docker compose logs -f'
alias dps='docker ps'
alias dpsa='docker ps -a'
alias dprune='docker system prune -af'

# ─── Node / pnpm ─────────────────────────────────────────────────────────────
alias ni='pnpm install'
alias nd='pnpm dev'
alias nb='pnpm build'
alias nr='pnpm run'

# ─── Zed ─────────────────────────────────────────────────────────────────────
alias z.='zed .'

# ─── Go ──────────────────────────────────────────────────────────────────────
export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin

# ─── fzf ─────────────────────────────────────────────────────────────────────
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# ─── mise ────────────────────────────────────────────────────────────────────
eval "$(~/.local/bin/mise activate zsh)"
EOF

ok ".zshrc configured"

# ─── 5. Homebrew Apps ────────────────────────────────────────────────────────
log "Installing CLI tools via Homebrew..."
brew install fzf git curl wget

# fzf shell integration
$(brew --prefix)/opt/fzf/install --all --no-bash --no-fish 2>/dev/null || true

ok "CLI tools installed"

# ─── 6. Docker Desktop ───────────────────────────────────────────────────────
log "Installing Docker Desktop..."
brew install --cask docker
ok "Docker Desktop installed — launch it manually once to complete setup"

# ─── 7. Google Chrome ────────────────────────────────────────────────────────
log "Installing Google Chrome..."
brew install --cask google-chrome
ok "Google Chrome installed"

# ─── 8. Zed Editor ───────────────────────────────────────────────────────────
log "Installing Zed..."
brew install --cask zed
ok "Zed installed"

# ─── 9. mise ─────────────────────────────────────────────────────────────────
log "Installing mise..."
curl https://mise.run | sh
export PATH="$HOME/.local/bin:$PATH"
eval "$(~/.local/bin/mise activate bash)"

mise use --global node@lts
mise use --global python@latest
mise use --global go@latest

# Enable pnpm via corepack
corepack enable pnpm

ok "mise + node + python + go + pnpm installed"

# ─── 10. JetBrains Mono Nerd Font ────────────────────────────────────────────
log "Installing JetBrains Mono Nerd Font..."
brew tap homebrew/cask-fonts 2>/dev/null || true
brew install --cask font-jetbrains-mono-nerd-font
ok "Font installed — set JetBrainsMonoNL Nerd Font Mono in your terminal"

# ─── 11. macOS Defaults ──────────────────────────────────────────────────────
log "Configuring macOS settings..."

# Dock
defaults write com.apple.dock orientation -string "bottom"
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide-time-modifier -float 0.3
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock tilesize -int 48

# Finder
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"  # List view
defaults write com.apple.finder _FXShowPosixPathInTitle -bool true
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"  # Search current folder

# Screenshots to ~/Desktop/Screenshots
mkdir -p ~/Desktop/Screenshots
defaults write com.apple.screencapture location ~/Desktop/Screenshots

# Keyboard - faster key repeat
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Trackpad - tap to click
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# Show all file extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Disable .DS_Store on network drives
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true

# Menu bar - show battery percentage
defaults write com.apple.menuextra.battery ShowPercent -bool true

# Restart affected apps
killall Dock Finder 2>/dev/null || true

ok "macOS configured"

# ─── Done ────────────────────────────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                    Setup Complete!                           ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║  Manual steps remaining:                                     ║"
echo "║  1. Open Docker Desktop to complete installation             ║"
echo "║  2. Set terminal font to JetBrainsMonoNL Nerd Font Mono      ║"
echo "║  3. Log out and back in for shell changes to take effect     ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
