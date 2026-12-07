#!/usr/bin/env bash
# Symlinks every file in the given packages (default: all) into $HOME,
# mirroring the repo's directory structure — GNU stow layout, no stow needed.
# Existing real files are moved to ~/.dotfiles-backup/<timestamp>/ first.
#
#   ./install.sh                # link everything
#   ./install.sh waybar zsh     # ...or just some packages
#   ./install.sh -n             # dry run: print what would happen, change nothing
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
ALL_PACKAGES=(hypr waybar kitty ccstatusline waypaper zsh git claude pictures
              vscode fontconfig wofi gtk bin kde xdg themes nano)

DRY_RUN=0
ARGS=()
for arg in "$@"; do
    case "$arg" in
        -n|--dry-run) DRY_RUN=1 ;;
        -h|--help)    sed -n '2,8p' "$0" | sed 's/^# \?//'; exit 0 ;;
        -*)           echo "!! unknown flag: $arg" >&2; exit 1 ;;
        *)            ARGS+=("$arg") ;;
    esac
done

PACKAGES=("${ARGS[@]:-${ALL_PACKAGES[@]}}")

# Per-machine overrides: hosts/$(hostname)/ is a package like any other, but
# always linked last, so a file both it and a shared package provide ends up
# pointing at the host's copy — even when relinking one package explicitly.
# Only the machine whose hostname it names picks it up — see hosts/README.md.
HOST_PKG="hosts/$(uname -n)"
if [ -d "$REPO/$HOST_PKG" ] && [[ " ${PACKAGES[*]} " != *" $HOST_PKG "* ]]; then
    PACKAGES+=("$HOST_PKG")
fi

# Every mutating command goes through this, so --dry-run is one code path.
run() {
    if (( DRY_RUN )); then
        printf 'would:'; printf ' %q' "$@"; printf '\n'
    else
        "$@"
    fi
}

for pkg in "${PACKAGES[@]}"; do
    case "$pkg" in sddm|reflector)
        echo "!! $pkg is system config, not a \$HOME package — see README (sudo cp)" >&2
        exit 1
    esac
    if [ ! -d "$REPO/$pkg" ]; then
        echo "!! unknown package: $pkg (available: ${ALL_PACKAGES[*]})" >&2
        exit 1
    fi
    while IFS= read -r -d '' src; do
        rel="${src#"$REPO/$pkg/"}"
        dest="$HOME/$rel"
        run mkdir -p "$(dirname "$dest")"
        if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$src" ]; then
            continue  # already linked
        fi
        if [ -L "$dest" ] && [[ "$(readlink "$dest")" == "$REPO"/* ]]; then
            # an old link into this repo (its file moved): nothing to back up,
            # and a "backup" would just be another dead link
            run rm "$dest"
        elif [ -e "$dest" ] || [ -L "$dest" ]; then
            run mkdir -p "$BACKUP/$(dirname "$rel")"
            run mv "$dest" "$BACKUP/$rel"
            echo "backed up: ~/$rel"
        fi
        run ln -s "$src" "$dest"
        echo "linked: ~/$rel"
    done < <(find "$REPO/$pkg" -type f -print0)
done

# Links whose repo file was moved, renamed or deleted are left dangling by the
# loop above. Remove those — only symlinks that point into this repo and
# resolve to nothing. Each package owns the tree two levels below $HOME that
# its files live in (~/.config/hypr, ~/.local/bin, ~/Pictures/Wallpaper), and
# that tree is searched recursively, so a link in a directory the repo no
# longer has any files in (a deleted UserConfigs/, say) is found too. The
# shallower directories (~, ~/.config) are shared with everything else, so
# they're only searched one level deep.
declare -A DEEP=() SHALLOW=([$HOME]=1)
for pkg in "${PACKAGES[@]}"; do
    while IFS= read -r -d '' src; do
        rel="$(dirname "${src#"$REPO/$pkg/"}")"
        [ "$rel" = . ] && continue
        IFS=/ read -ra part <<< "$rel"
        SHALLOW[$HOME/${part[0]}]=1
        (( ${#part[@]} >= 2 )) && DEEP[$HOME/${part[0]}/${part[1]}]=1
    done < <(find "$REPO/$pkg" -type f -print0)
done
prune() {  # $1 = directory, rest = extra find args (e.g. -maxdepth 1)
    local root=$1 link parent
    shift
    [ -d "$root" ] || return 0
    while IFS= read -r -d '' link; do
        case "$(readlink "$link")" in "$REPO"/*) ;; *) continue ;; esac
        run rm "$link"
        echo "removed dangling: ~/${link#"$HOME/"}"
        # and the directory it was in, if that emptied it (never the root)
        parent="$(dirname "$link")"
        if [ "$parent" != "$root" ]; then
            run rmdir "$parent" 2>/dev/null || true
        fi
    done < <(find "$root" "$@" -xtype l -print0 2>/dev/null)
}
for dir in "${!DEEP[@]}";    do prune "$dir"; done
for dir in "${!SHALLOW[@]}"; do prune "$dir" -maxdepth 1; done

# oh-my-zsh + powerlevel10k are git clones, not packages. Cloned directly
# rather than run through omz's install.sh, which would overwrite the ~/.zshrc
# symlink this script just created.
if [[ " ${PACKAGES[*]} " == *" zsh "* ]]; then
    OMZ="$HOME/.oh-my-zsh"
    P10K="$OMZ/custom/themes/powerlevel10k"
    if [ ! -d "$OMZ" ]; then
        echo "cloning oh-my-zsh"
        run git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git "$OMZ"
    fi
    if [ ! -d "$P10K" ]; then
        echo "cloning powerlevel10k"
        run git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K"
    fi
    # history ghost-text + live command colouring (enabled in .zshrc plugins)
    for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
        if [ ! -d "$OMZ/custom/plugins/$plugin" ]; then
            echo "cloning $plugin"
            run git clone --depth=1 "https://github.com/zsh-users/$plugin.git" \
                "$OMZ/custom/plugins/$plugin"
        fi
    done
fi

# GTK theme (Catppuccin Mocha, green accent) — downloaded into ~/.themes, not vendored here
if [[ " ${PACKAGES[*]} " == *" gtk "* ]]; then
    GTK_THEME_NAME="catppuccin-mocha-green-standard+default"
    GTK_THEME_URL="https://github.com/catppuccin/gtk/releases/download/v1.0.3/$GTK_THEME_NAME.zip"
    if [ ! -d "$HOME/.themes/$GTK_THEME_NAME" ]; then
        echo "downloading GTK theme: $GTK_THEME_NAME"
        run mkdir -p "$HOME/.themes"
        if (( DRY_RUN )); then
            echo "would: curl -sL $GTK_THEME_URL -o <tmp>.zip && bsdtar -xf <tmp>.zip -C $HOME/.themes"
        else
            # download to a file first: bsdtar reading the pipe can't seek, and a
            # mid-stream failure would leave a half-extracted theme behind
            GTK_TMP="$(mktemp --suffix=.zip)"
            trap 'rm -f "$GTK_TMP"' EXIT
            curl -sL --fail "$GTK_THEME_URL" -o "$GTK_TMP"
            bsdtar -xf "$GTK_TMP" -C "$HOME/.themes"
            rm -f "$GTK_TMP"
        fi
    fi
    # libadwaita (GTK4) apps ignore gtk-theme-name and read css straight from ~/.config/gtk-4.0
    run mkdir -p "$HOME/.config/gtk-4.0"
    run ln -sfn "$HOME/.themes/$GTK_THEME_NAME/gtk-4.0/gtk.css" "$HOME/.config/gtk-4.0/gtk.css"
    run ln -sfn "$HOME/.themes/$GTK_THEME_NAME/gtk-4.0/gtk-dark.css" "$HOME/.config/gtk-4.0/gtk-dark.css"
    run ln -sfn "$HOME/.themes/$GTK_THEME_NAME/gtk-4.0/assets" "$HOME/.config/gtk-4.0/assets"
    # xdg-desktop-portal-gtk (file choosers) reads the theme from dconf, not settings.ini
    if command -v gsettings >/dev/null; then
        run gsettings set org.gnome.desktop.interface gtk-theme "$GTK_THEME_NAME"
        run gsettings set org.gnome.desktop.interface color-scheme prefer-dark
    fi
fi

# waybar @imports a generated theme.css, wofi reads a generated style.css,
# zsh sources a generated p10k-theme.zsh and nano's whole nanorc is generated
# (colours + nanorc.base); none exists until the theme script has run once
# (waybar then logs an import error, the others come up unstyled).
if [[ " ${PACKAGES[*]} " =~ \ (themes|waybar|wofi|zsh|nano)\  ]]; then
    if [ -x "$HOME/.local/bin/theme" ] || (( DRY_RUN )); then
        echo "generating theme palette"
        run "$HOME/.local/bin/theme" apply
    else
        echo "!! ~/.local/bin/theme missing — link the bin package, then run: theme apply" >&2
    fi
fi

if (( DRY_RUN )); then
    echo "dry run — nothing was changed."
else
    echo "done. backups (if any) in $BACKUP"
    echo "not covered here: packages, services and SDDM — see the README."
fi
