#!/usr/bin/env bash
# =============================================================================
# bootstrap.sh - Reproduce this Omarchy 4.6 setup on a fresh Arch install
# =============================================================================
# Run this script as your regular user (never with sudo). It asks for sudo only
# when a system package, service, or /etc file needs to be changed.
#
# What it does, in order:
#   1. Verifies Arch Linux, Omarchy, the dotfiles checkout, and sudo access.
#   2. Installs missing packages, configures Java 25 and Zsh, and swaps in TLP.
#   3. Backs up conflicting config paths and stows the dotfiles with GNU Stow.
#   4. Clones/updates TPM and Antidote and installs tmux plugins.
#   5. Installs the system keyd config and TLP compatibility symlink.
#   6. Configures Git defaults and an Ed25519 SSH key (with optional agent).
#   7. Runs optional checks (Lazy.nvim sync, GitHub CLI authentication).
#
# Re-running is safe: packages and configs are only changed when needed, Stow
# uses --restow, and existing repo checkouts are fast-forwarded when possible.
#
# Environment overrides:
#   DOTFILES_DIR  Path to this checkout (defaults to the script's directory)
#   GIT_NAME      Global git user.name  (defaults to sajjad-thedev)
#   GIT_EMAIL     Global git user.email and SSH key comment
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Configuration and runtime state
# -----------------------------------------------------------------------------

# Command-line flags.
DRY_RUN=0
ASSUME_YES=0

# User identity defaults. Sourced from the environment so other users can
# override them without editing the script.
GIT_NAME=${GIT_NAME:-sajjad-thedev}
GIT_EMAIL=${GIT_EMAIL:-sajjad.thedev@gmail.com}

# Where this script lives and what HOME it manages.
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
HOME_DIR=${HOME:?HOME must be set}
DOTFILES_DIR=${DOTFILES_DIR:-$SCRIPT_DIR}

# Timestamped backup directory, created lazily only when something is moved.
BACKUP_DIR=

# Counts shown at the end of the run: OK, WARN, SKIP, ERR.
declare -A SUMMARY=([OK]=0 [WARN]=0 [SKIP]=0 [ERR]=0)

# The Stow packages managed by this repository.
STOW_PACKAGES=(nvim hypr foot tmux zsh scripts)

# Paths that may already exist before Stow runs. Regular files or directories
# are moved to BACKUP_DIR; existing symlinks are left for Stow to validate.
STOW_CONFLICT_TARGETS=(
  "$HOME_DIR/.config/nvim"
  "$HOME_DIR/.config/hypr"
  "$HOME_DIR/.config/foot"
  "$HOME_DIR/.config/tmux"
  "$HOME_DIR/.zshrc"
  "$HOME_DIR/.zsh_plugins.txt"
  "$HOME_DIR/.local/bin/tmux-sessionizer"
  "$HOME_DIR/.local/bin/tmux-sessionizer.sh"
)

# Packages installed with pacman -S --needed. Keep these grouped by purpose so
# it is easy to see why each dependency is present.
PACKAGES=(
  # Build tools and version control
  base-devel git github-cli lazygit
  # JavaScript/npm tooling and archive helpers
  nodejs npm unzip tar gzip curl wget
  # C/C++ toolchain and debuggers
  clang gcc cmake ninja gdb valgrind
  # Python and command-line utilities
  python python-pip ruff sqlite ripgrep fd fzf jq
  # Terminal utilities
  bat eza zoxide btop mpv wl-clipboard
  # Java toolchain
  jdk21-openjdk jdk25-openjdk maven gradle
  # Shell, multiplexer, Stow, input remapping, and battery management
  zsh tmux stow keyd tlp tlp-pd
)

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------

usage() {
  cat <<'USAGE'
Usage: bootstrap.sh [--dry-run] [--yes] [--help]

Prepare Omarchy 4.6 dotfiles, packages, and user tools.
Set DOTFILES_DIR to use a dotfiles checkout at another location.
Set GIT_NAME and GIT_EMAIL to override the default Git identity.

  --dry-run  Show planned actions without changing the system
  --yes      Skip safe confirmations and make pacman non-interactive
  --help     Show this help
USAGE
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

# -----------------------------------------------------------------------------
# Output helpers
# -----------------------------------------------------------------------------

# Refuse to run as root so files in $HOME keep the regular user's ownership.
if (( EUID == 0 )); then
  printf 'Run this bootstrap as your regular user; it invokes sudo only when needed.\n' >&2
  exit 1
fi

# Enable colours only when writing to a terminal that supports them.
if [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ $(tput colors 2>/dev/null || printf 0) -ge 8 ]]; then
  C_OK=$(tput setaf 2)
  C_WARN=$(tput setaf 3)
  C_SKIP=$(tput setaf 6)
  C_ERR=$(tput setaf 1)
  C_RESET=$(tput sgr0)
else
  C_OK= C_WARN= C_SKIP= C_ERR= C_RESET=
fi

# Print one status line and increment its summary counter.
status() {
  local level=$1 message=$2 color=
  case "$level" in
    OK) color=$C_OK ;;
    WARN) color=$C_WARN ;;
    SKIP) color=$C_SKIP ;;
    ERR) color=$C_ERR ;;
  esac
  SUMMARY["$level"]=$((SUMMARY["$level"] + 1))
  printf '  %s%-6s%s %s\n' "$color" "[$level]" "$C_RESET" "$message"
}

# Print a visually separated section heading.
section() {
  printf '\n┌─ %s\n' "$1"
}

# Run a privileged command, or just show it during a dry run.
run_sudo() {
  if (( DRY_RUN )); then
    printf '  [DRY-RUN] sudo'
    printf ' %q' "$@"
    printf '\n'
  else
    sudo "$@"
  fi
}

# -----------------------------------------------------------------------------
# Reusable helpers
# -----------------------------------------------------------------------------

# Move an existing non-symlink path out of the way before Stow runs.
# Symlinks are skipped because `stow --restow` can evaluate them itself; any
# moved path is preserved under ~/.dotfiles_backup_<timestamp>_XXXXXX/.
backup_home_path() {
  local path=$1 relative
  [[ "$path" == "$HOME_DIR/"* ]] || {
    status ERR "Refusing to back up path outside HOME: $path"
    return 1
  }
  if [[ ! -e "$path" && ! -L "$path" ]]; then
    return 0
  fi
  if [[ -L "$path" ]]; then
    status WARN "Existing symlink left in place for Stow to evaluate: $path"
    return 0
  fi
  relative=${path#"$HOME_DIR"/}
  if (( DRY_RUN )); then
    status WARN "Would back up conflicting path: $path"
    return 0
  fi
  if [[ -z "$BACKUP_DIR" ]]; then
    BACKUP_DIR=$(mktemp -d "$HOME_DIR/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)_XXXXXX")
  fi
  mkdir -p -- "$BACKUP_DIR/$(dirname -- "$relative")"
  mv -- "$path" "$BACKUP_DIR/$relative"
  status OK "Backed up $path -> $BACKUP_DIR/$relative"
}

# Clone a repository shallowly, or fast-forward an existing checkout.
clone_or_update() {
  local name=$1 url=$2 destination=$3
  if [[ -d "$destination/.git" ]]; then
    if (( DRY_RUN )); then
      status OK "Would update $name at $destination"
    elif git -C "$destination" pull --ff-only; then
      status OK "Updated $name at $destination"
    else
      status WARN "Could not fast-forward $name at $destination"
    fi
  elif [[ -e "$destination" ]]; then
    status WARN "$name destination exists but is not a Git checkout: $destination"
  elif (( DRY_RUN )); then
    status OK "Would clone $name into $destination"
  else
    git clone --depth 1 "$url" "$destination"
    status OK "Cloned $name into $destination"
  fi
}

# -----------------------------------------------------------------------------
# Step 1: Verify the environment
# -----------------------------------------------------------------------------

check_environment() {
  section "Environment"

  if [[ ! -f /etc/arch-release ]]; then
    status ERR "Arch Linux was not detected (/etc/arch-release missing)"
    exit 1
  fi
  status OK "Arch Linux detected"

  if command -v omarchy >/dev/null 2>&1; then
    local version
    version=$(omarchy version 2>/dev/null || true)
    if [[ -n "$version" ]]; then
      status OK "Omarchy detected: $version"
      [[ "$version" == *4.6* ]] || status WARN "Target is Omarchy 4.6; review this system's version before continuing"
    else
      status OK "Omarchy command detected"
    fi
  else
    status ERR "Omarchy command was not found"
    exit 1
  fi

  if [[ ! -d "$DOTFILES_DIR" ]]; then
    status ERR "Dotfiles directory does not exist: $DOTFILES_DIR"
    exit 1
  fi
  local package
  for package in "${STOW_PACKAGES[@]}"; do
    if [[ ! -d "$DOTFILES_DIR/$package" ]]; then
      status ERR "Missing Stow package: $DOTFILES_DIR/$package"
      exit 1
    fi
  done
  status OK "All required Stow package directories are present"

  if (( DRY_RUN )); then
    status SKIP "sudo validation skipped in dry-run mode"
  else
    if ! command -v sudo >/dev/null 2>&1; then
      status ERR "sudo is required for system package and service setup"
      exit 1
    fi
    # Prompt once up front so the rest of the run does not ask for passwords.
    sudo -v
    status OK "sudo access confirmed"
  fi
}

# -----------------------------------------------------------------------------
# Step 2: Install packages and configure system defaults
# -----------------------------------------------------------------------------

install_packages() {
  section "Packages"

  local package
  local -a missing_packages=()
  for package in "${PACKAGES[@]}"; do
    if pacman -Q "$package" >/dev/null 2>&1; then
      status SKIP "$package is already installed"
    else
      missing_packages+=("$package")
    fi
  done

  if ((${#missing_packages[@]})); then
    if (( DRY_RUN )); then
      printf '  [DRY-RUN] pacman -S --needed'
      (( ASSUME_YES )) && printf ' --noconfirm'
      printf ' %s\n' "${missing_packages[*]}"
      status OK "Would install ${#missing_packages[@]} missing package(s)"
    else
      local -a pacman_args=(-S --needed)
      (( ASSUME_YES )) && pacman_args+=(--noconfirm)
      run_sudo pacman "${pacman_args[@]}" "${missing_packages[@]}"
      status OK "Installed missing packages with pacman -S --needed"
    fi
  else
    status SKIP "All requested packages are already installed"
  fi

  # TLP conflicts with the power-profiles-daemon fork installed by Omarchy.
  if pacman -Q omarchy-power-profiles-daemon >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      status WARN "Would remove omarchy-power-profiles-daemon before enabling TLP"
    else
      local -a remove_args=(-Rns)
      (( ASSUME_YES )) && remove_args+=(--noconfirm)
      run_sudo pacman "${remove_args[@]}" omarchy-power-profiles-daemon
      status OK "Removed omarchy-power-profiles-daemon"
    fi
  else
    status SKIP "omarchy-power-profiles-daemon is not installed"
  fi
}

configure_java_and_shell() {
  section "Java and shell"

  if command -v archlinux-java >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      status OK "Would set java-25-openjdk as the default Java runtime"
    elif [[ $(archlinux-java get 2>/dev/null || true) == java-25-openjdk ]]; then
      status SKIP "java-25-openjdk is already the default"
    else
      run_sudo archlinux-java set java-25-openjdk
      status OK "Set java-25-openjdk as the default Java runtime"
    fi
  else
    status WARN "archlinux-java is unavailable; Java default was not changed"
  fi

  if command -v zsh >/dev/null 2>&1; then
    local user_name current_shell zsh_path
    user_name=$(id -un)
    current_shell=$(getent passwd "$user_name" | cut -d: -f7)
    zsh_path=$(command -v zsh)
    if [[ "$current_shell" == "$zsh_path" ]]; then
      status SKIP "Zsh is already the default shell"
    elif (( DRY_RUN )); then
      status OK "Would set Zsh as the default shell for $user_name"
    else
      run_sudo usermod --shell "$zsh_path" "$user_name"
      status OK "Set Zsh as the default shell for $user_name"
    fi
  else
    status WARN "Zsh is unavailable; default shell was not changed"
  fi
}

# -----------------------------------------------------------------------------
# Step 3: Stow dotfiles
# -----------------------------------------------------------------------------

stow_dotfiles() {
  section "Stow dotfiles"

  if (( ! DRY_RUN )); then
    mkdir -p "$HOME_DIR/.local/bin"
  fi

  # Prefer tmux-sessionizer.sh when present; otherwise use the extensionless
  # script that Stow links into ~/.local/bin.
  local sessionizer_source=
  if [[ -f "$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer.sh" ]]; then
    sessionizer_source="$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer.sh"
  elif [[ -f "$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer" ]]; then
    sessionizer_source="$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer"
  fi

  if [[ -n "$sessionizer_source" ]]; then
    if (( DRY_RUN )); then
      status OK "Would ensure the sessionizer source is executable: $sessionizer_source"
    else
      chmod +x "$sessionizer_source"
      status OK "Made sessionizer source executable"
    fi
  else
    status WARN "No sessionizer source found (.sh or manifest extensionless path)"
  fi

  local target
  for target in "${STOW_CONFLICT_TARGETS[@]}"; do
    backup_home_path "$target"
  done

  if (( DRY_RUN )); then
    printf '  [DRY-RUN] stow --restow -t %q %s\n' "$HOME_DIR" "${STOW_PACKAGES[*]}"
    status OK "Would restow all manifest packages"
  else
    stow --dir="$DOTFILES_DIR" --restow -t "$HOME_DIR" "${STOW_PACKAGES[@]}"
    status OK "Restowed nvim, hypr, foot, tmux, zsh, and scripts"
  fi

  # Confirm the XDG tmux configuration exists after stowing.
  if (( DRY_RUN )); then
    if [[ -f "$DOTFILES_DIR/tmux/.config/tmux/tmux.conf" ]]; then
      status OK "Would restow the XDG tmux config to ~/.config/tmux/tmux.conf"
    else
      status WARN "No tmux config found at tmux/.config/tmux/tmux.conf"
    fi
  elif [[ -e "$HOME_DIR/.config/tmux/tmux.conf" ]]; then
    status OK "XDG tmux config is present at ~/.config/tmux/tmux.conf"
  else
    status WARN "Stow did not create ~/.config/tmux/tmux.conf"
  fi

  # Provide ~/.local/bin/tmux-sessionizer.sh as a compatibility alias. Never
  # replace an unrelated existing file at that path.
  if [[ -n "$sessionizer_source" ]]; then
    if (( DRY_RUN )); then
      status OK "Would ensure ~/.local/bin/tmux-sessionizer.sh is executable"
    elif [[ -L "$HOME_DIR/.local/bin/tmux-sessionizer.sh" ]] &&
      [[ $(readlink -f -- "$HOME_DIR/.local/bin/tmux-sessionizer.sh") == "$(readlink -f -- "$sessionizer_source")" ]]; then
      chmod +x "$sessionizer_source"
      status OK "Sessionizer executable is ready at ~/.local/bin/tmux-sessionizer.sh"
    elif [[ -e "$HOME_DIR/.local/bin/tmux-sessionizer.sh" || -L "$HOME_DIR/.local/bin/tmux-sessionizer.sh" ]]; then
      status WARN "Existing ~/.local/bin/tmux-sessionizer.sh does not point to this checkout; left untouched"
    elif [[ -e "$HOME_DIR/.local/bin/tmux-sessionizer" ]]; then
      ln -s "tmux-sessionizer" "$HOME_DIR/.local/bin/tmux-sessionizer.sh"
      chmod +x "$sessionizer_source"
      status OK "Sessionizer executable is ready at ~/.local/bin/tmux-sessionizer.sh"
    else
      status WARN "Stow did not create the sessionizer executable"
    fi
  fi

  # Older Neovim setups used plugin/after/transparency.lua to override theme
  # transparency. Remove that obsolete override, backing up regular files.
  local transparency_file="$HOME_DIR/.config/nvim/plugin/after/transparency.lua"
  if [[ -e "$transparency_file" || -L "$transparency_file" ]]; then
    if (( DRY_RUN )); then
      status WARN "Would remove Neovim transparency override: $transparency_file"
    elif [[ -L "$transparency_file" ]]; then
      rm -- "$transparency_file"
      status OK "Removed Neovim transparency override"
    else
      backup_home_path "$transparency_file"
      status OK "Removed Neovim transparency override (preserved in backup)"
    fi
  else
    status SKIP "Neovim transparency override is absent"
  fi
}

# -----------------------------------------------------------------------------
# Step 4: Install shell and tmux plugin managers
# -----------------------------------------------------------------------------

install_user_tools() {
  section "User tools"

  if (( ! DRY_RUN )); then
    mkdir -p "$HOME_DIR/.tmux/plugins"
  fi
  clone_or_update TPM https://github.com/tmux-plugins/tpm.git "$HOME_DIR/.tmux/plugins/tpm"
  clone_or_update Antidote https://github.com/mattmc3/antidote.git "$HOME_DIR/.antidote"

  if [[ -x "$HOME_DIR/.tmux/plugins/tpm/bin/install_plugins" ]]; then
    if (( DRY_RUN )); then
      status OK "Would install configured tmux plugins with TPM"
    elif "$HOME_DIR/.tmux/plugins/tpm/bin/install_plugins"; then
      status OK "Installed configured tmux plugins"
    else
      status WARN "TPM plugin installation failed; rerun its install_plugins command"
    fi
  else
    status SKIP "TPM install_plugins is not available"
  fi
}

# -----------------------------------------------------------------------------
# Step 5: System services and files
# -----------------------------------------------------------------------------

configure_keyd() {
  local keyd_source="$DOTFILES_DIR/keyd/default.conf"
  local keyd_target=/etc/keyd/default.conf

  if [[ ! -f "$keyd_source" ]]; then
    status WARN "keyd/default.conf is missing; keyd configuration was not changed"
    return 0
  fi

  if [[ -f "$keyd_target" ]] && cmp -s "$keyd_source" "$keyd_target"; then
    status SKIP "keyd configuration already matches"
  elif (( DRY_RUN )); then
    status OK "Would copy keyd/default.conf to $keyd_target"
  else
    if [[ -e "$keyd_target" || -L "$keyd_target" ]]; then
      run_sudo mv -- "$keyd_target" "$keyd_target.dotfiles-backup.$(date +%Y%m%d_%H%M%S)"
    fi
    run_sudo install -D -m 0644 "$keyd_source" "$keyd_target"
    status OK "Installed keyd configuration"
  fi

  if (( DRY_RUN )); then
    status OK "Would enable and restart keyd"
  else
    run_sudo systemctl enable keyd.service
    run_sudo systemctl restart keyd.service
    status OK "Enabled and restarted keyd"
  fi
}

configure_power_management() {
  if command -v systemctl >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      status OK "Would enable and start tlp.service"
    elif systemctl list-unit-files tlp.service --no-legend 2>/dev/null | grep -q '^tlp\.service'; then
      run_sudo systemctl enable --now tlp.service
      status OK "Enabled and started TLP"
    else
      status WARN "tlp.service was not found; TLP was not enabled"
    fi
  else
    status WARN "systemctl is unavailable; TLP service was not enabled"
  fi

  # Keep a compatible command name for tools that expect powerprofilesctl.
  if [[ -x /usr/bin/tlpctl ]]; then
    local link=/usr/local/bin/powerprofilesctl
    if [[ -L "$link" && $(readlink -- "$link") == /usr/bin/tlpctl ]]; then
      status SKIP "powerprofilesctl compatibility symlink is already correct"
    elif [[ -e "$link" || -L "$link" ]]; then
      status WARN "$link already exists and was left untouched"
    elif (( DRY_RUN )); then
      status OK "Would link /usr/bin/tlpctl to $link"
    else
      run_sudo ln -s /usr/bin/tlpctl "$link"
      status OK "Created TLP powerprofilesctl compatibility symlink"
    fi
  else
    status WARN "/usr/bin/tlpctl was not found; compatibility symlink was not created"
  fi
}

# -----------------------------------------------------------------------------
# Step 6: Git and SSH
# -----------------------------------------------------------------------------

configure_git() {
  section "Git and SSH"

  if (( DRY_RUN )); then
    status OK "Would set the requested global Git identity and defaults"
  else
    git config --global user.name "$GIT_NAME"
    git config --global user.email "$GIT_EMAIL"
    git config --global init.defaultBranch main
    git config --global pull.rebase false
    git config --global push.autoSetupRemote true
    status OK "Configured global Git identity and defaults"
  fi
}

configure_ssh() {
  if (( ! DRY_RUN )); then
    mkdir -p "$HOME_DIR/.ssh"
    chmod 700 "$HOME_DIR/.ssh"
  fi

  if [[ ! -f "$HOME_DIR/.ssh/id_ed25519" ]]; then
    if (( ASSUME_YES )); then
      status SKIP "SSH key generation needs a passphrase choice; create it from the post-install checklist"
    elif (( DRY_RUN )); then
      status OK "Would offer interactive Ed25519 SSH key generation"
    elif command -v ssh-keygen >/dev/null 2>&1; then
      ssh-keygen -t ed25519 -C "$GIT_EMAIL" -f "$HOME_DIR/.ssh/id_ed25519"
      status OK "Generated Ed25519 SSH key"
    else
      status WARN "ssh-keygen is unavailable; SSH key was not generated"
    fi
  else
    status SKIP "Ed25519 SSH key already exists"
  fi

  if [[ -f "$HOME_DIR/.ssh/id_ed25519.pub" ]] &&
    command -v wl-copy >/dev/null 2>&1 &&
    [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    if (( DRY_RUN )); then
      status OK "Would copy the SSH public key to the Wayland clipboard"
    elif wl-copy < "$HOME_DIR/.ssh/id_ed25519.pub"; then
      status OK "Copied SSH public key; add it to your GitHub account"
    else
      status WARN "Could not copy SSH key to clipboard"
    fi
  else
    status SKIP "SSH public key clipboard step needs a key and active Wayland session"
  fi

  if [[ -n "${SSH_AUTH_SOCK:-}" && -S "${SSH_AUTH_SOCK:-/nonexistent}" ]]; then
    status OK "An SSH agent is available in this session"
    if [[ -f "$HOME_DIR/.ssh/id_ed25519" ]] && ! ssh-add -l 2>/dev/null | grep -q 'ED25519'; then
      if (( DRY_RUN )); then
        status OK "Would offer to add the Ed25519 key to the active agent"
      elif (( ASSUME_YES )); then
        status SKIP "Adding the SSH key may require its passphrase; run ssh-add manually"
      elif ssh-add "$HOME_DIR/.ssh/id_ed25519"; then
        status OK "Added Ed25519 key to the active SSH agent"
      else
        status WARN "Could not add the key to the active SSH agent"
      fi
    fi
  elif command -v systemctl >/dev/null 2>&1 &&
    systemctl --user list-unit-files ssh-agent.service --no-legend 2>/dev/null | grep -q '^ssh-agent\.service'; then
    if (( DRY_RUN )); then
      status OK "Would enable and start the user ssh-agent.service"
    elif systemctl --user enable --now ssh-agent.service; then
      status OK "Enabled and started the user SSH agent"
    else
      status WARN "Could not start the user ssh agent service"
    fi
  else
    status WARN "No active SSH agent or user ssh-agent.service was found"
  fi
}

# -----------------------------------------------------------------------------
# Step 7: Optional post-install checks
# -----------------------------------------------------------------------------

run_optional_checks() {
  section "Optional checks"

  if command -v nvim >/dev/null 2>&1; then
    if (( DRY_RUN )); then
      status OK "Would run Lazy.nvim sync"
    elif nvim --headless "+Lazy! sync" +qa; then
      status OK "Neovim Lazy.nvim sync completed"
    else
      status WARN "Neovim Lazy.nvim sync failed; inspect plugin output and retry"
    fi
  else
    status SKIP "nvim is unavailable; Lazy.nvim sync skipped"
  fi

  if command -v gh >/dev/null 2>&1; then
    if gh auth status >/dev/null 2>&1; then
      status OK "GitHub CLI is authenticated"
    else
      status WARN "GitHub CLI is not authenticated; run gh auth login"
    fi
  else
    status SKIP "gh is unavailable; authentication check skipped"
  fi
}

# -----------------------------------------------------------------------------
# Final summary and manual follow-up
# -----------------------------------------------------------------------------

print_summary() {
  section "Summary"
  printf '  %-6s %d\n' '[OK]' "${SUMMARY[OK]}"
  printf '  %-6s %d\n' '[WARN]' "${SUMMARY[WARN]}"
  printf '  %-6s %d\n' '[SKIP]' "${SUMMARY[SKIP]}"
  printf '  %-6s %d\n' '[ERR]' "${SUMMARY[ERR]}"
  if [[ -n "$BACKUP_DIR" ]]; then
    printf '  Backup: %s\n' "$BACKUP_DIR"
  fi

  cat <<CHECKLIST

Post-Install Checklist
  • Start ssh-agent, add ~/.ssh/id_ed25519 with ssh-add, then add its public key to GitHub.
  • Run gh auth login.
  • Run hyprctl reload from the Omarchy session.
  • Verify Git email with: git config --global user.email
    Expected: $GIT_EMAIL
CHECKLIST
}

# -----------------------------------------------------------------------------
# Main
# -----------------------------------------------------------------------------

main() {
  printf 'Omarchy dotfiles bootstrap\n'
  printf 'Dotfiles: %s\n' "$DOTFILES_DIR"
  (( DRY_RUN )) && printf 'Mode: dry run\n'

  check_environment
  install_packages
  configure_java_and_shell
  stow_dotfiles
  install_user_tools
  section "System configuration"
  configure_keyd
  configure_power_management
  configure_git
  configure_ssh
  run_optional_checks
  print_summary
}

main
