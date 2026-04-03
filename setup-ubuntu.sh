#!/bin/bash

# ═══════════════════════════════════════════════════════════════════════════════
# Ubuntu Dev Machine Setup Script
# Covers: apt packages, zsh, docker, mise, fonts, GNOME settings, apps
# ═══════════════════════════════════════════════════════════════════════════════

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║      Ubuntu Dev Machine Setup            ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ─── Helper ──────────────────────────────────────────────────────────────────
log() { echo -e "\n\033[1;34m▶ $1\033[0m"; }
ok()  { echo -e "\033[1;32m✔ $1\033[0m"; }

# ─── 1. System Update & Build Essentials ─────────────────────────────────────
log "Updating system and installing build essentials..."
sudo apt update && sudo apt upgrade -y
sudo apt install -y build-essential curl wget git unzip software-properties-common \
    ca-certificates gnupg lsb-release
ok "System updated and build essentials installed"

# ─── 2. Zsh ─────────────────────────────────────────────────────────────────
log "Installing Zsh..."
sudo apt install -y zsh
if [ "$SHELL" != "$(which zsh)" ]; then
    chsh -s "$(which zsh)"
fi
ok "Zsh installed and set as default shell"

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

# ─── Go ──────────────────────────────────────────────────────────────────────
export GOPATH=$HOME/go
export PATH=$PATH:$GOPATH/bin

# ─── fzf ─────────────────────────────────────────────────────────────────────
[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh

# ─── mise ────────────────────────────────────────────────────────────────────
eval "$(~/.local/bin/mise activate zsh)"
EOF

ok ".zshrc configured"

# ─── 5. CLI Tools ───────────────────────────────────────────────────────────
log "Installing CLI tools..."
sudo apt install -y fzf ripgrep

# fzf shell integration
if [ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]; then
    cp /usr/share/doc/fzf/examples/key-bindings.zsh ~/.fzf.zsh
fi

ok "CLI tools installed"

# ─── 6. Docker Engine ───────────────────────────────────────────────────────
log "Installing Docker Engine..."
if ! command -v docker &>/dev/null; then
    # Add Docker's official GPG key
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg

    # Add the repository
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    # Add current user to docker group
    sudo usermod -aG docker "$USER"
fi
ok "Docker Engine installed"

# ─── 7. Google Chrome ────────────────────────────────────────────────────────
log "Installing Google Chrome..."
if ! command -v google-chrome &>/dev/null; then
    wget -q -O /tmp/google-chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
    sudo apt install -y /tmp/google-chrome.deb
    rm -f /tmp/google-chrome.deb
fi
ok "Google Chrome installed"

# ─── 8. Zed Editor ───────────────────────────────────────────────────────────
log "Installing Zed..."
if ! command -v zed &>/dev/null; then
    curl -fsSL https://zed.dev/install.sh | sh
fi
ok "Zed installed"

# ─── 9. mise ─────────────────────────────────────────────────────────────────
log "Installing mise..."
if ! command -v mise &>/dev/null; then
    curl https://mise.run | sh
fi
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
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
if [ ! -d "$FONT_DIR" ]; then
    mkdir -p "$FONT_DIR"
    FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"
    wget -q -O /tmp/JetBrainsMono.zip "$FONT_URL"
    unzip -o /tmp/JetBrainsMono.zip -d "$FONT_DIR"
    rm -f /tmp/JetBrainsMono.zip
    fc-cache -fv
fi
ok "Font installed — set JetBrainsMonoNL Nerd Font Mono in your terminal"

# ─── 11. GNOME Settings ─────────────────────────────────────────────────────
log "Configuring GNOME settings..."

if command -v gsettings &>/dev/null; then
    # Dock
    gsettings set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM'
    gsettings set org.gnome.shell.extensions.dash-to-dock autohide true
    gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 48
    gsettings set org.gnome.shell.extensions.dash-to-dock show-trash false

    # File manager - list view
    gsettings set org.gnome.nautilus.preferences default-folder-viewer 'list-view'
    gsettings set org.gnome.nautilus.list-view default-visible-columns "['name', 'size', 'type', 'date_modified']"

    # Show hidden files
    gsettings set org.gtk.gtk4.Settings.FileChooser show-hidden true 2>/dev/null || true

    # Keyboard - faster key repeat
    gsettings set org.gnome.desktop.peripherals.keyboard repeat-interval 30
    gsettings set org.gnome.desktop.peripherals.keyboard delay 250

    # Show battery percentage
    gsettings set org.gnome.desktop.interface show-battery-percentage true

    # Dark theme
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

    ok "GNOME configured"
else
    ok "GNOME not detected — skipping desktop settings"
fi

# ─── Done ────────────────────────────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                    Setup Complete!                           ║"
echo "╠══════════════════════════════════════════════════════════════╣"
echo "║  Manual steps remaining:                                     ║"
echo "║  1. Log out and back in for docker group + shell changes     ║"
echo "║  2. Set terminal font to JetBrainsMonoNL Nerd Font Mono      ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
