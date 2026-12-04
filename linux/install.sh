#!/bin/bash
#
# linux/install.sh — headless Linux (no sudo) equivalent of bootstrap.sh + install.sh.
# Installs zsh + the CLI tools the configs use into ~/.local/share/dots-env via
# micromamba (conda-forge, aarch64/x86_64), then links the portable packages.
# Skips macOS-only / GUI packages: ghostty, firefox, apple, pi (see README note).
set -eu
cd "$(dirname "$0")/.."
ENV=~/.local/share/dots-env
export MAMBA_ROOT_PREFIX=~/.local/share/mamba
STAMP="bak.$(date +%Y%m%d%H%M%S)"

arch=$(uname -m); case "$arch" in aarch64) mm=linux-aarch64 ;; x86_64) mm=linux-64 ;; *) echo "unsupported: $arch"; exit 1 ;; esac
if [ ! -x ~/.local/bin/micromamba ]; then
    mkdir -p ~/.local/bin; tmp=$(mktemp -d)
    curl -fsSL "https://micro.mamba.pm/api/micromamba/$mm/latest" | tar -xj -C "$tmp" bin/micromamba
    install -m755 "$tmp/bin/micromamba" ~/.local/bin/micromamba; rm -rf "$tmp"
fi
PKGS="zsh eza bat fzf zoxide git-delta lazygit yazi gh file"
if [ -d "$ENV/conda-meta" ]; then   # re-run: add/update in place
    ~/.local/bin/micromamba install -y -q -p "$ENV" -c conda-forge $PKGS
else
    ~/.local/bin/micromamba create -y -q -p "$ENV" -c conda-forge $PKGS
fi
~/.local/bin/micromamba remove -y -q -p "$ENV" delta 2>/dev/null || true   # unrelated python pkg from a first attempt

# Move aside real files stow would collide with; keep machine-local git config.
if [ -f ~/.gitconfig ] && [ ! -L ~/.gitconfig ]; then
    [ -e ~/.gitconfig.local ] || cp ~/.gitconfig ~/.gitconfig.local   # safe.directory etc. → include'd local file
    mv ~/.gitconfig ~/.gitconfig.$STAMP
fi
for f in .zshrc .zprofile .tmux.conf .vimrc .gitignore_global; do
    [ -e ~/$f ] && [ ! -L ~/$f ] && mv ~/$f ~/$f.$STAMP
done

export PATH="$ENV/bin:$PATH"

# Minimal stow: file-level symlinks (no folding), honours .stow-local-ignore.
link_pkg() {  # link_pkg <target-dir> <pkg>...
    local target="$1" pkg file rel pat skip; shift
    for pkg in "$@"; do
        while IFS= read -r file; do
            rel="${file#"$pkg"/}"; skip=0
            [ "$rel" = .stow-local-ignore ] && continue
            if [ -f "$pkg/.stow-local-ignore" ]; then
                while IFS= read -r pat; do
                    [ -n "$pat" ] && case "$rel" in "$pat"|"$pat"/*) skip=1 ;; esac
                done < "$pkg/.stow-local-ignore"
            fi
            [ "$skip" = 1 ] && continue
            mkdir -p "$(dirname "$target/$rel")"
            [ -e "$target/$rel" ] && [ ! -L "$target/$rel" ] && mv "$target/$rel" "$target/$rel.$STAMP"
            ln -sfn "$PWD/$file" "$target/$rel"
        done < <(find "$pkg" -type f)
    done
}
link_pkg ~ git tmux vim zsh
link_pkg ~/.config lazygit yazi

# Claude Code: stow files individually (settings.json is merged, not linked, so
# /model and machine-local choices don't dirty the repo).
mkdir -p ~/.claude
for item in CLAUDE.md statusline.sh commands hooks; do
    [ -e ~/.claude/$item ] && [ ! -L ~/.claude/$item ] && mv ~/.claude/$item ~/.claude/$item.$STAMP
    ln -sfn "$PWD/claude/.claude/$item" ~/.claude/$item
done
[ -f ~/.claude/settings.json ] || echo '{}' > ~/.claude/settings.json
jq -s '.[0] * (.[1] | {model, tui, theme} | with_entries(select(.value != null)))' \
    claude/.claude/settings.json ~/.claude/settings.json > ~/.claude/settings.json.new \
    && mv ~/.claude/settings.json.new ~/.claude/settings.json

# skills/ also holds Claude-managed state (synced/) — link only our skills into it
mkdir -p ~/.claude/skills
for d in claude/.claude/skills/*/; do ln -sfn "$PWD/${d%/}" ~/.claude/skills/"$(basename "$d")"; done

# zsh plugins
mkdir -p ~/.zsh_plugins
for p in zsh-syntax-highlighting zsh-autosuggestions; do
    [ -d ~/.zsh_plugins/$p ] || git clone --depth=1 "https://github.com/zsh-users/$p.git" ~/.zsh_plugins/$p
done

# Can't chsh without root → bash hands interactive sessions to zsh.
if ! grep -q 'dots: exec zsh' ~/.bashrc; then
    cat >> ~/.bashrc <<'RC'

# dots: exec zsh  (no chsh without root)
if [[ $- == *i* && -z ${ZSH_VERSION:-} && -x ~/.local/share/dots-env/bin/zsh ]]; then
    export SHELL=~/.local/share/dots-env/bin/zsh
    exec "$SHELL" -l
fi
RC
fi
# Machine-local env (untracked): CUDA + keep landing in the team workspace like .bash_profile did.
[ -f ~/.zprofile.local ] || cat > ~/.zprofile.local <<'LOCAL'
path+=(/usr/local/cuda/bin /opt/bin)
[[ -o login && $PWD == $HOME ]] && cd /srv/qa-team-workspace 2>/dev/null
LOCAL
echo "Done. Open a new shell. On the laptop, for Ghostty terminfo: infocmp -x xterm-ghostty | ssh <host> tic -x -"
