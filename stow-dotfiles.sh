#!/usr/bin/env bash
# =============================================================================
# stow-dotfiles.sh - Link this repository's configs into $HOME with GNU Stow
# =============================================================================
# Use this for quick day-to-day restowing. For a fresh machine, prefer
# ./bootstrap.sh, which also installs packages and system tools.
#
# Existing conflicting files/directories are moved to
# ~/.dotfiles_backup_<timestamp>/ before Stow runs. Re-running is safe:
# symlinks that already point into this checkout are left alone.
#
# Packages are stowed in this order:
#   foot hypr nvim scripts tmux zsh
# =============================================================================

set -euo pipefail

# -----------------------------------------------------------------------------
# Configuration
# -----------------------------------------------------------------------------

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="$HOME"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="$HOME_DIR/.dotfiles_backup_$TIMESTAMP"

# Stow packages to link. Each directory contains paths mirroring $HOME.
PACKAGES=(foot hypr nvim scripts tmux zsh)

# Paths that may conflict with Stow. These are also used to decide what to
# back up before running Stow.
TARGETS=(
  "$HOME_DIR/.config/foot"
  "$HOME_DIR/.config/hypr"
  "$HOME_DIR/.config/nvim"
  "$HOME_DIR/.config/tmux"
  "$HOME_DIR/.zshrc"
  "$HOME_DIR/.zsh_plugins.txt"
  "$HOME_DIR/.local/bin/tmux-sessionizer"
  "$HOME_DIR/.local/bin/tmux-sessionizer.sh"
)

# -----------------------------------------------------------------------------
# Start
# -----------------------------------------------------------------------------

if ! command -v stow >/dev/null 2>&1; then
  printf 'Error: GNU Stow is required (install the "stow" package).\n' >&2
  exit 1
fi

echo "=== Dotfiles Stow Script ==="
echo "Dotfiles dir: $DOTFILES_DIR"
echo "Target dir:   $HOME_DIR"
echo ""

# -----------------------------------------------------------------------------
# Back up conflicting paths
# -----------------------------------------------------------------------------

BACKED_UP=0
for target in "${TARGETS[@]}"; do
  # Skip symlinks that already point into this checkout; this makes re-runs
  # idempotent and avoids moving our own links into the backup directory.
  if [[ -L "$target" ]]; then
    resolved="$(readlink -f -- "$target" || true)"
    if [[ "$resolved" == "$DOTFILES_DIR"/* ]]; then
      continue
    fi
  fi

  if [[ -e "$target" || -L "$target" ]]; then
    # Create the backup directory only when there is something to preserve.
    if [[ $BACKED_UP -eq 0 ]]; then
      mkdir -p "$BACKUP_DIR"
      echo "Created backup directory: $BACKUP_DIR"
      BACKED_UP=1
    fi
    rel_path="${target#"$HOME_DIR"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel_path")"
    echo "Backing up: $target -> $BACKUP_DIR/$rel_path"
    mv "$target" "$BACKUP_DIR/$rel_path"
  fi
done

if [[ $BACKED_UP -eq 0 ]]; then
  echo "No existing conflicting files needed backing up."
fi

# -----------------------------------------------------------------------------
# Stow packages
# -----------------------------------------------------------------------------

echo ""
echo "Ensuring required target directories exist..."
mkdir -p "$HOME_DIR/.config" "$HOME_DIR/.local/bin"

# The sessionizer is executed directly, so make sure its source is executable.
if [[ -f "$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer" ]]; then
  chmod +x "$DOTFILES_DIR/scripts/.local/bin/tmux-sessionizer"
fi

echo ""
echo "Stowing packages: ${PACKAGES[*]}..."
stow --dir="$DOTFILES_DIR" --restow -t "$HOME_DIR" "${PACKAGES[@]}"

# -----------------------------------------------------------------------------
# Compatibility symlink
# -----------------------------------------------------------------------------

echo ""
echo "Setting up compatibility symlinks..."
# Some tools/docs refer to tmux-sessionizer.sh; keep it pointing at the
# extensionless executable without overwriting an unrelated existing file.
if [[ ! -e "$HOME_DIR/.local/bin/tmux-sessionizer.sh" && ! -L "$HOME_DIR/.local/bin/tmux-sessionizer.sh" ]]; then
  if [[ -e "$HOME_DIR/.local/bin/tmux-sessionizer" ]]; then
    ln -s "tmux-sessionizer" "$HOME_DIR/.local/bin/tmux-sessionizer.sh"
    echo "Linked ~/.local/bin/tmux-sessionizer.sh -> tmux-sessionizer"
  fi
fi

echo ""
echo "=== Stow completed successfully! ==="
