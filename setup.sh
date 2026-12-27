#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf '%s\n' \
        'Usage: ./setup.sh [-t|--theme helius|luna|all] [-c|--color COLOR|all] [-l|--libadwaita] [--gtk-only]' \
        'Build and install GTK and GNOME Shell themes from source.' \
        'Colors: amber, amethyst, cobalt, copper, crimson, lagoon, pine, rose, slate.' \
        'The default is all 18 combinations. Libadwaita is skipped when either filter is all.'
}

theme=all
color=all
libadwaita=false
build_options=()
while (( $# )); do
    case $1 in
        -t|--theme)
            if (( $# < 2 )); then
                printf 'Missing theme.\n' >&2
                usage >&2
                exit 2
            fi
            theme=${2,,}
            shift
            ;;
        -c|--color)
            if (( $# < 2 )); then
                printf 'Missing color.\n' >&2
                usage >&2
                exit 2
            fi
            color=${2,,}
            shift
            ;;
        -l|--l|-libadwaita|--libadwaita) libadwaita=true ;;
        --gtk-only) build_options+=(--gtk-only) ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

case $theme in
    helius|luna|all) ;;
    *) printf 'Invalid theme: %s\n' "$theme" >&2; usage >&2; exit 2 ;;
esac
case $color in
    amber|amethyst|cobalt|copper|crimson|lagoon|pine|rose|slate|all) ;;
    *) printf 'Invalid color: %s\n' "$color" >&2; usage >&2; exit 2 ;;
esac
if [[ $libadwaita == true && ( $theme == all || $color == all ) ]]; then
    printf 'Skipping libadwaita: select one theme and color to enable the override.\n' >&2
    libadwaita=false
fi

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
python3 "$root/build.py" --install --theme "$theme" --color "$color" "${build_options[@]}"
if [[ $libadwaita == true ]]; then
    bash "$root/install.sh" --override "$theme-$color"
fi
