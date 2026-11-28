
#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
config=${XDG_CONFIG_HOME:-"$HOME/.config"}
variants=(Cold Neutral Warm)
uuid=workspace-preview-borders@monoyou.local
variant=all
mode=full
folders=false
cursors=false
extension=false
adwaita=
release=v1.0.1

die() {
    printf '%s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'HELP'
Usage: ./setup.sh [--variant cold|neutral|warm|all]
                  [--gtk-only|--extras-only]
                  [--icons] [--cursors] [--extension]
                  [--libadwaita cold|neutral|warm]

Without arguments, opens the interactive menu.
With arguments, installs GTK and GNOME Shell themes
for all three variants by default.

Options:
  --variant       Select a tonal variant or all variants.
  --gtk-only      Install GTK 3 and GTK 4 themes only.
  --extras-only   Install only the selected extras.
  --icons         Install MonoYou Folders.
  --cursors       Install MonoYou Cursors.
  --extension     Install Workspace Preview Borders.
  --libadwaita    Apply a variant to the user's GTK 4 configuration.
  -h, --help      Show this help message.

MonoYou Folders requires Papirus-Dark.
HELP
}

if (( $# == 0 )); then
    printf 'Variants: 1) Cold  2) Neutral  3) Warm  4) All\n'
    read -r -p 'Select [4]: ' answer

    case ${answer:-4} in
        1) variant=cold;;
        2) variant=neutral;;
        3) variant=warm;;
        4) :;;
        *) die 'Invalid variant.';;
    esac

    printf 'Install: 1) GTK and Shell  2) GTK only  3) Extras only\n'
    read -r -p 'Select [1]: ' answer

    case ${answer:-1} in
        1) :;;
        2) mode=gtk;;
        3) mode=extras;;
        *) die 'Invalid option.';;
    esac

    read -r -p 'Install folder icons from GitHub? [y/N] ' answer
    [[ ${answer,,} != y ]] || folders=true

    read -r -p 'Install cursor themes from GitHub? [y/N] ' answer
    [[ ${answer,,} != y ]] || cursors=true

    if [[ $mode != gtk ]]; then
        read -r -p 'Install Workspace Preview Borders? [y/N] ' answer
        [[ ${answer,,} != y ]] || extension=true
    fi

    if [[ $mode != extras ]]; then
        read -r -p 'Apply GTK 4 override to libadwaita? Enter cold, neutral or warm (Enter to skip): ' adwaita
    fi
fi

while (( $# )); do
    case $1 in
        --variant)
            variant=${2:?Specify a variant.}
            shift
            ;;
        --gtk-only)
            mode=gtk
            ;;
        --extras-only)
            mode=extras
            ;;
        --icons)
            folders=true
            ;;
        --cursors)
            cursors=true
            ;;
        --extension)
            extension=true
            ;;
        --libadwaita)
            adwaita=${2:?Specify a libadwaita variant.}
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "Unknown option: $1"
            ;;
    esac
    shift
done

case $variant in
    cold|neutral|warm)
        variants=("${variant^}")
        ;;
    all)
        :
        ;;
    *)
        die "Invalid variant: $variant"
        ;;
esac

case $adwaita in
    '')
        :
        ;;
    cold|neutral|warm)
        [[ $mode != extras && ( $variant == all || $variant == "$adwaita" ) ]] ||
            die 'The libadwaita variant must be included in the GTK theme selection.'
        ;;
    *)
        die "Invalid libadwaita variant: $adwaita"
        ;;
esac

if [[ $mode == extras && $folders == false && $cursors == false && $extension == false ]]; then
    die 'Select at least one extra.'
fi

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
trap 'exit 1' HUP INT TERM

download() {
    local package="monoyou-$1"

    mkdir -p "$work/$1"

    curl -fsSL --retry 2 \
        "https://github.com/edwardzerov2/$package/releases/download/$release/$package-$release.tar.gz" \
        -o "$work/$1.tar.gz"

    tar -xzf "$work/$1.tar.gz" -C "$work/$1"
}

# Prepare each replacement on the destination filesystem, keeping the previous
# copy available as a backup and restoring it if the final move fails.
install_tree() {
    local source=$1 destination=$2 parent staged backup=

    parent=$(dirname -- "$destination")
    mkdir -p -- "$parent"
    staged=$(mktemp -d "$parent/.monoyou-install.XXXXXX")

    if ! cp -a -- "$source/." "$staged/"; then
        rm -rf -- "$staged"
        return 1
    fi

    if [[ -e $destination || -L $destination ]]; then
        backup=$(mktemp -d "$parent/.monoyou-backup.XXXXXX")
        mv -T -- "$destination" "$backup/$(basename -- "$destination")"
    fi

    if ! mv -T -- "$staged" "$destination"; then
        if [[ -n $backup ]]; then
            mv -T -- "$backup/$(basename -- "$destination")" "$destination"
        fi

        rm -rf -- "$staged"
        return 1
    fi

    printf 'Installed: %s\n' "$destination"

    if [[ -n $backup ]]; then
        printf 'Backup: %s\n' "$backup"
    fi
}

if $folders; then
    download folders
fi

if $cursors; then
    download cursors
fi

if [[ $mode != extras ]]; then
    build_options=(--directory "$work/themes" --variant "$variant")

    if [[ $mode == gtk ]]; then
        build_options+=(--gtk-only)
    fi

    python3 "$root/build.py" "${build_options[@]}" >/dev/null
fi

for name in "${variants[@]}"; do
    if [[ $mode != extras ]]; then
        staged="$work/themes/MonoYou-$name-Compact"
        destination="$data/themes/MonoYou-$name-Compact"

        if [[ $mode == gtk && -d $destination/gnome-shell ]]; then
            cp -a -- "$destination/gnome-shell" "$staged/"
        fi

        install_tree "$staged" "$destination"
    fi

    if $folders; then
        theme="MonoYou-Folders-$name"

        install_tree \
            "$work/folders/monoyou-folders-$release/icons/$theme" \
            "$data/icons/$theme"
    fi

    if $cursors; then
        for theme in "MonoYou-Cursors-$name" "MonoYou-Cursors-$name-Semantic"; do
            install_tree \
                "$work/cursors/cursor-themes/$theme" \
                "$data/icons/$theme"
        done
    fi
done

if [[ -n $adwaita ]]; then
    staged="$work/libadwaita"
    source="$work/themes/MonoYou-${adwaita^}-Compact/gtk-4.0"

    mkdir -p "$staged"

    if [[ -d $config/gtk-4.0 ]]; then
        cp -a -- "$config/gtk-4.0/." "$staged/"
    fi

    rm -f -- "$staged/gtk.css" "$staged/gtk-dark.css"

    if [[ -e $staged/monoyou-assets || -L $staged/monoyou-assets ]]; then
        mv -- "$staged/monoyou-assets" "$work/previous-monoyou-assets"
    fi

    cp -a -- "$source/assets" "$staged/monoyou-assets"

    sed -E "s|(url\\([\"']?)assets/|\\1monoyou-assets/|g" \
        "$source/gtk.css" > "$staged/gtk.css"

    ln -s gtk.css "$staged/gtk-dark.css"

    install_tree "$staged" "$config/gtk-4.0"
fi

if $extension; then
    install_tree \
        "$root/extensions/$uuid" \
        "$data/gnome-shell/extensions/$uuid"

    printf 'Sign out and back into GNOME, then enable Workspace Preview Borders in the Extensions app.\n'
fi

if $folders; then
    printf 'MonoYou Folders requires Papirus-Dark.\n'
fi
