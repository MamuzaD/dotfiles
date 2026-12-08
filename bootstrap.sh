#!/usr/bin/env bash
set -euo pipefail

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DOTFILES_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
LOCAL_BIN="$HOME/.local/bin"
CONFIG_FILE="$DOTFILES_DIR/bootstrap.local"
SKIP=() # skip things by folder or file
[[ -f "$CONFIG_FILE" ]] && source "$CONFIG_FILE"
CHANGES=0
LINKED=" " # dests handled this run, so the stale check skips them

# dry-run
DRY_RUN=false
case "${1:-}" in
"") ;;
-n | --dry-run) DRY_RUN=true ;;
*) # help
  echo "usage: ./bootstrap.sh [-n|--dry-run]" >&2
  exit 2
  ;;
esac

link() {
  local src=$1
  local dest=$2

  # skipped in bootstrap.local
  local rel=${src#"$DOTFILES_DIR"/}
  [[ " ${SKIP[*]-} " == *" ${rel%%/*} "* || " ${SKIP[*]-} " == *" $(basename "$src") "* ]] && return

  LINKED+="$dest "

  # already linked
  [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]] && return

  CHANGES=$((CHANGES + 1))

  # a link pointing somewhere else gets replaced, say where it pointed
  if [[ -L "$dest" ]]; then
    if $DRY_RUN; then
      echo "Would replace $dest (was -> $(readlink "$dest"))"
    else
      echo "Replacing $dest (was -> $(readlink "$dest"))"
    fi
  # a real file or folder gets backed up
  elif [[ -e "$dest" ]]; then
    local backup
    backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    if $DRY_RUN; then
      echo "Would back up $dest -> $backup"
    else
      echo "Backing up $dest -> $backup"
      mv "$dest" "$backup"
    fi
  fi

  if $DRY_RUN; then
    echo "Would link $dest -> $src"
    return
  fi

  # create symlink
  mkdir -p "$(dirname "$dest")"
  ln -sfn "$src" "$dest"
  echo "Linked $dest -> $src"
}
# ---------------- links ----------------

# --- terminals ---
# alacritty/ is for windows (%APPDATA%\alacritty), copied over by hand
if [[ "$OSTYPE" == darwin* ]]; then
  link "$DOTFILES_DIR/ghostty" "$XDG_CONFIG_HOME/ghostty"
fi

# --- zsh ---
link "$DOTFILES_DIR/zsh/.zshrc" "$HOME/.zshrc"
link "$DOTFILES_DIR/zsh/.zshenv" "$HOME/.zshenv"
link "$DOTFILES_DIR/zsh/.zprofile" "$HOME/.zprofile"

# --- nvim ---
link "$DOTFILES_DIR/nvim" "$XDG_CONFIG_HOME/nvim"
if [[ -z "$(ls -A "$DOTFILES_DIR/nvim" 2>/dev/null)" ]]; then
  echo "warning: nvim/ is empty, run: git submodule update --init" >&2
fi

# --- multiplexers ---
link "$DOTFILES_DIR/rex" "$XDG_CONFIG_HOME/rex"
link "$DOTFILES_DIR/tmux" "$XDG_CONFIG_HOME/tmux"

# --- git ---
link "$DOTFILES_DIR/git/config" "$XDG_CONFIG_HOME/git/config"
link "$DOTFILES_DIR/lazygit" "$XDG_CONFIG_HOME/lazygit"

# --- scripts ---
for script in "$DOTFILES_DIR"/bin/*; do
  case "$(basename "$script")" in
  # mac only
  pbcopyfile | wallpaper) [[ "$OSTYPE" == darwin* ]] || continue ;;
  esac
  link "$script" "$LOCAL_BIN/$(basename "$script")"
done

# --- package managers ---
link "$DOTFILES_DIR/npm/npmrc" "$HOME/.npmrc"
link "$DOTFILES_DIR/pnpm/config.yaml" "$XDG_CONFIG_HOME/pnpm/config.yaml"

# ---------------------------------------

# stale links
for dest in "$LOCAL_BIN"/*; do
  [[ -L "$dest" && ! -e "$dest" && "$(readlink "$dest")" == "$DOTFILES_DIR"/* ]] || continue
  [[ "$LINKED" == *" $dest "* ]] && continue
  CHANGES=$((CHANGES + 1))
  if $DRY_RUN; then
    echo "Would remove stale $dest"
  else
    rm "$dest"
    echo "Removed stale $dest"
  fi
done

if ((CHANGES == 0)); then
  echo "Everything already linked"
elif $DRY_RUN; then
  echo "$CHANGES to change, run without -n to apply"
fi
