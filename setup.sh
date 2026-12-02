#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf '%s\n' \
        'Usage: ./setup.sh [-t|--theme cold|neutral|warm|all] [-l|--libadwaita] [--gtk-only]' \
        'Build and install GTK and GNOME Shell themes from source.' \
        'The default is all three variants. Libadwaita requires one explicit variant.'
}

variant=all
libadwaita=false
build_options=()
while (( $# )); do
    case $1 in
        -t|--t|-theme|--theme|--variant)
            if (( $# < 2 )); then
                printf 'Missing theme variant.\n' >&2
                usage >&2
                exit 2
            fi
            variant=${2,,}
            shift
            ;;
        -l|--l|-libadwaita|--libadwaita) libadwaita=true ;;
        --gtk-only) build_options+=(--gtk-only) ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

case $variant in
    cold|neutral|warm|all) ;;
    *) printf 'Invalid theme variant: %s\n' "$variant" >&2; usage >&2; exit 2 ;;
esac
if [[ $libadwaita == true && $variant == all ]]; then
    printf 'Libadwaita requires a single theme variant. Use -t cold, -t neutral, or -t warm.\n' >&2
    exit 2
fi

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
python3 "$root/build.py" --install --variant "$variant" "${build_options[@]}"
if [[ $libadwaita == true ]]; then
    bash "$root/install.sh" --override "$variant"
fi
