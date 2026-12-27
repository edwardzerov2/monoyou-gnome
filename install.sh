#!/usr/bin/env bash
# Keep the entry point last so a truncated piped script cannot start an install.
set -euo pipefail
export LC_ALL=C

xdg() {
    if [[ $1 == /* ]]; then printf '%s' "$1"; else printf '%s' "$HOME/$2"; fi
}

data=$(xdg "${XDG_DATA_HOME:-}" .local/share)
config=$(xdg "${XDG_CONFIG_HOME:-}" .config)
state=$(xdg "${XDG_STATE_HOME:-}" .local/state)/monoyou
owner=edwardzerov2
uuid=workspace-preview-borders@monoyou.local
variants=(cold neutral warm)
modes=(helius luna)
colors=(amber amethyst cobalt copper crimson lagoon pine rose slate)
kinds=(gtk shell folders cursors semantic)
ids=()
for variant in "${variants[@]}"; do
    for kind in "${kinds[@]}"; do ids+=("$kind-$variant"); done
done
for mode in "${modes[@]}"; do
    for color in "${colors[@]}"; do
        ids+=("gtk-$mode-$color" "shell-$mode-$color")
    done
done
ids+=(borders)

declare -A versions=() latest_tags=()
declare -a destinations=() staged=() saved=() committed=()
version_pattern='^v?[0-9]+\.[0-9]+\.[0-9]+$'

warn() { printf 'Warning: %s\n' "$*" >&2; }
fail() { printf 'Error: %s\n' "$*" >&2; return 1; }
exists() { [[ -e $1 || -L $1 ]]; }

ask() {
    local answer
    while :; do
        printf '%s' "$1" >&9
        IFS= read -r -u 9 answer || exit 1
        case ${answer,,} in
            y|yes) return 0 ;;
            n|no) return 1 ;;
            '') [[ $2 == yes ]]; return ;;
        esac
    done
}

tty_input() {
    if ! { exec 9<>/dev/tty; } 2>/dev/null; then
        fail 'An interactive terminal is required.'
        exit 1
    fi
}

describe() {
    id=$1
    kind=${id%%-*}
    variant=${id#*-}
    theme="MonoYou-${variant^}-Compact"
    if [[ $variant == helius-* || $variant == luna-* ]]; then
        local mode=${variant%%-*} color=${variant#*-}
        theme="MonoYou-${mode^}-${color^}"
    fi
    group=gnome
    repo=gnome
    case $kind in
        gtk) path="$data/themes/$theme/gtk-4.0"; label="GTK ${variant^}" ;;
        shell) path="$data/themes/$theme/gnome-shell"; label="GNOME Shell ${variant^}" ;;
        folders) path="$data/icons/MonoYou-Folders-${variant^}"; repo=folders; group=shared; label="Folders ${variant^}" ;;
        cursors|semantic)
            path="$data/icons/MonoYou-Cursors-${variant^}"
            label="Cursors ${variant^}"
            if [[ $kind == semantic ]]; then path+=-Semantic; label+=' Semantic'; fi
            repo=cursors; group=shared ;;
        borders) path="$data/gnome-shell/extensions/$uuid"; label='Workspace Borders' ;;
    esac
}

# The central registry is a JSON object mapping component IDs to stable tags.
# Its own writer emits one entry per line. Legacy theme markers are read in place.
load_state() {
    local registry line entry value legacy profile legacy_path
    local pattern='^[[:space:]]*"([a-z-]+)":[[:space:]]*"(v?[0-9]+\.[0-9]+\.[0-9]+)"[,]?[[:space:]]*$'
    for registry in gnome shared; do
        [[ -f $state/$registry/installed.json ]] || continue
        while IFS= read -r line; do
            if [[ $line =~ $pattern ]]; then
                entry=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]}
                [[ " ${ids[*]} " == *" $entry "* ]] || continue
                describe "$entry"
                if [[ $group == "$registry" ]]; then versions[$entry]=$value; fi
            fi
        done < "$state/$registry/installed.json"
    done
    for entry in "${ids[@]}"; do
        describe "$entry"
        [[ ! ${versions[$id]+tracked} ]] || continue
        [[ ! -f $state/$group/installed.json ]] || continue
        legacy_path=$path
        if [[ $kind == gtk || $kind == shell ]]; then legacy_path=${path%/*}; fi
        [[ -d $legacy_path && ! -L $legacy_path && -f $legacy_path/.monoyou-version && ! -L $legacy_path/.monoyou-version ]] || continue
        legacy=$(<"$legacy_path/.monoyou-version")
        [[ $legacy =~ $version_pattern ]] || continue
        profile=
        if [[ -f $legacy_path/.monoyou-profile && ! -L $legacy_path/.monoyou-profile ]]; then profile=$(<"$legacy_path/.monoyou-profile"); fi
        case $kind in
            gtk) [[ $profile == *gtk* || $profile == full || ( -z $profile && ( -d $path || -d $legacy_path/gtk-3.0 ) ) ]] || continue ;;
            shell) [[ $profile == *shell* || $profile == full || ( -z $profile && -d $path ) ]] || continue ;;
        esac
        versions[$id]=$legacy
    done
}

write_state() {
    local registry=$1 entry delimiter=
    {
        printf '{'
        for entry in "${ids[@]}"; do
            describe "$entry"
            [[ $group == "$registry" && ${versions[$entry]+tracked} ]] || continue
            printf '%s\n  "%s": "%s"' "$delimiter" "$entry" "${versions[$entry]}"
            delimiter=,
        done
        printf '\n}\n'
    } > "$2"
}

required() {
    local root=$1 type=$2
    [[ ! -L $root ]] || return 1
    case $type in
        gtk3|gtk4) [[ -s $root/gtk.css && -s $root/gtk-dark.css && -s $root/assets/check-symbolic.svg ]] ;;
        shell) [[ -s $root/gnome-shell.css ]] ;;
        folders) [[ -s $root/index.theme && -s $root/64x64/places/folder.svg ]] ;;
        cursors|semantic) [[ -s $root/index.theme && -s $root/cursors/left_ptr ]] ;;
        borders) [[ -s $root/metadata.json && -s $root/extension.js && -s $root/prefs.js && -s $root/schemas/gschemas.compiled ]] ;;
    esac
}

present() {
    exists "$path" || { [[ $kind == gtk ]] && exists "${path%/*}/gtk-3.0"; }
}

healthy() {
    if [[ $kind == gtk ]]; then
        required "${path%/*}/gtk-3.0" gtk3 && required "$path" gtk4
    else
        required "$path" "$kind"
    fi
}

inventory() {
    local entry health
    for entry in "${ids[@]}"; do
        describe "$entry"
        if ! present && [[ ! ${versions[$id]+tracked} ]]; then continue; fi
        health=broken
        if healthy; then health=healthy; fi
        printf '%s\t%s\t%s\t%s\t%s\n' "$id" "$label" "$repo" "${versions[$id]:--}" "$health"
    done
}

fetch() {
    local url=$1 output=$2 code
    if ! code=$(curl -sSL --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 10 --max-time 120 -w '%{http_code}' -o "$output" "$url"); then
        fail "Download failed: $url"
        return 1
    fi
    case $code in
        200) ;;
        404) return 4 ;;
        *) fail "GitHub returned HTTP $code: $url" ;;
    esac
}

# Resolve the stable release through GitHub's download redirect, without the
# unauthenticated REST API. Pin the manifest and all packages to that tag.
paired_manifest() {
    local tag=$1 file="$work/gnome-$1-SHA256SUMS"
    [[ -f $file ]] && return 0
    fetch "https://github.com/$owner/monoyou-gnome/releases/download/$tag/SHA256SUMS" "$file.tmp" || return $?
    if ! python3 - "$file.tmp" "${colors[@]}" <<'MANIFEST'
import re, sys
from pathlib import Path
expected = {f"monoyou-gnome-{color}.tar.gz" for color in sys.argv[2:]}
seen = set()
for line in Path(sys.argv[1]).read_text().splitlines():
    m = re.fullmatch(r"([0-9a-f]{64}) [ *](monoyou-gnome-[a-z]+\.tar\.gz)", line)
    if not m or m[2] not in expected or m[2] in seen:
        sys.exit("Invalid GNOME checksum manifest")
    seen.add(m[2])
if seen != expected:
    sys.exit("Incomplete GNOME checksum manifest")
MANIFEST
    then
        fail 'Invalid GNOME checksum manifest.'
        return 1
    fi
    mv -- "$file.tmp" "$file"
}

paired_latest() {
    local url="https://github.com/$owner/monoyou-gnome/releases/latest/download/SHA256SUMS"
    local response status redirect prefix="https://github.com/$owner/monoyou-gnome/releases/download/"
    response=$(curl -sS --proto '=https' --retry 2 --connect-timeout 10 --max-time 120 -o /dev/null -w '%{http_code} %{redirect_url}' "$url") || return 1
    status=${response%% *}
    redirect=${response#* }
    case $status in
        301|302|303|307|308)
            [[ $redirect == "$prefix"*/SHA256SUMS ]] || { fail 'Unexpected GNOME release redirect.'; return 1; }
            latest=${redirect#"$prefix"}
            latest=${latest%/SHA256SUMS}
            [[ $latest =~ $version_pattern && $latest =~ ^v?2\. ]] || { fail 'Unsupported GNOME release tag.'; return 1; }
            paired_manifest "$latest" || { fail 'Could not validate the current release manifest.'; return 1; }
            ;;
        404) return 4 ;; # A pre-pair release may not ship a manifest.
        *) fail "GitHub returned HTTP $status while resolving GNOME release." ;;
    esac
}

release() {
    local project=$1 tag api="https://api.github.com/repos/$owner/monoyou-$1/releases/latest"
    if [[ $project == gnome && ( $kind == gtk || $kind == shell ) && $variant =~ ^(cold|neutral|warm)$ ]]; then
        latest=v1.0.0
        return 0
    fi
    if [[ ! ${latest_tags[$project]+cached} ]]; then
        latest_tags[$project]=
        if [[ $project == gnome ]]; then
            local code=0
            paired_latest || code=$?
            case $code in
                0) latest_tags[$project]=$latest; return 0 ;;
                4) ;; # Only an absent manifest permits legacy metadata lookup.
                *) return "$code" ;;
            esac
        fi
        if fetch "$api" "$work/latest-$project"; then
            tag=$(sed -nE 's/^[[:space:]]*"tag_name":[[:space:]]*"(v?[0-9]+\.[0-9]+\.[0-9]+)"[[:space:]]*,?[[:space:]]*$/\1/p' "$work/latest-$project")
            if [[ $tag =~ $version_pattern ]]; then latest_tags[$project]=$tag; fi
        fi
    fi
    latest=${latest_tags[$project]}
    if [[ $project == gnome && ( $kind == gtk || $kind == shell ) ]]; then
        case $variant in
            cold|neutral|warm) latest=v1.0.0 ;;
            *) [[ $latest =~ ^v?2\. ]] || { fail 'MonoYou GNOME 2.x stable release unavailable.'; return 1; } ;;
        esac
    fi
    [[ -n $latest ]] || fail "Stable release unavailable for MonoYou $project."
}

newer() {
    [[ ${1#v} != "${2#v}" && $(printf '%s\n' "${1#v}" "${2#v}" | sort -V | tail -n1) == "${1#v}" ]]
}

# GNU tar's escape quoting makes control characters and backslashes visible.
# Only regular files, directories and relative symbolic links are supported.
# Reject ambiguous names, duplicate members, and members under symbolic links.
validate_archive() {
    local archive=$1
    tar --quoting-style=escape -tvzf "$archive" > "$work/members" || return 1
    awk '
        function name_ok(name) {
            return name ~ /^[A-Za-z0-9_.@+\/-]+$/ && name !~ /^\// && name !~ /\/\// &&
                   name !~ /(^|\/)\.\.?($|\/)/
        }
        {
            type=substr($1,1,1); name=$6
            sub(/\/$/, "", name)
            if (!name_ok(name) || name in types) exit 1
            if (type == "l") {
                if (NF != 8 || $7 != "->" || $8 !~ /^[A-Za-z0-9_.@+\/-]+$/ || $8 ~ /^\//) exit 1
                n=split(name, parts, "/")-1
                m=split($8, target, "/")
                for (i=1; i<=m; i++) {
                    if (target[i] == "..") { if (--n < 0) exit 1 }
                    else if (target[i] != "." && target[i] != "") n++
                }
            } else if ((type != "-" && type != "d") || NF != 6) exit 1
            types[name]=type
        }
        END {
            if (!NR) exit 1
            for (name in types) {
                parent=name
                while (sub(/\/[^/]+$/, "", parent))
                    if (parent in types && types[parent] != "d") exit 1
            }
        }
    ' "$work/members"
}

safe_tree() {
    local root=$1 link target canonical
    [[ -d $root && ! -L $root ]] || return 1
    canonical=$(realpath -e -- "$root") || return 1
    find "$root" -type l -print0 > "$work/links" || return 1
    while IFS= read -r -d '' link; do
        target=$(readlink -- "$link") || return 1
        [[ $target != /* ]] || return 1
        target=$(realpath -e -- "$link") || return 1
        [[ $target == "$canonical/"* ]] || return 1
    done < "$work/links"
}

release_metadata() {
    local project=$1 tag=$2
    metadata="$work/release-$project-$tag.json"
    if [[ ! -f $metadata ]]; then
        if [[ ${latest_tags[$project]:-} == "$tag" && -f $work/latest-$project ]]; then
            cp -- "$work/latest-$project" "$metadata" || return 1
        else
            fetch "https://api.github.com/repos/$owner/monoyou-$project/releases/tags/$tag" "$metadata" || return $?
        fi
    fi
}

package() {
    local package_name code archive metadata digest= layout= candidate= manifest=
    if [[ $repo == gnome && ( $1 == v2.* || $1 == 2.* ) ]]; then
        if paired_manifest "$1"; then
            manifest="$work/gnome-$1-SHA256SUMS"
        else
            code=$?
            [[ $code == 4 ]] || return "$code"
            release_metadata "$repo" "$1" || return $?
        fi
    fi
    case $kind in
        gtk|shell)
            case $variant in
                helius-*|luna-*)
                    candidate="monoyou-gnome-${variant#*-}"
                    if [[ -n $manifest ]]; then
                        package_name=$candidate
                    else
                        package_name=$(python3 - "$metadata" "$candidate" "monoyou-gnome-${variant%%-*}" <<'SELECT'
import json, sys
with open(sys.argv[1]) as f:
    release = json.load(f)
if release.get("draft") or release.get("prerelease"):
    raise SystemExit("Stable release asset missing")
names = {asset["name"] for asset in release["assets"]}
# Select the paired archive whenever advertised. Do not mask a broken
# pair by falling back to the older per-mode layout.
for name in sys.argv[2:]:
    if name + ".tar.gz" in names:
        print(name)
        break
else:
    sys.exit(4)
SELECT
                        ) || return $?
                    fi
                    if [[ $package_name == "$candidate" ]]; then layout=pair; else layout=mode; fi ;;
                *) package_name="monoyou-gnome-${variant^}-$1" ;;
            esac ;;
        folders|cursors|semantic) package_name="monoyou-$repo-$1" ;;
        borders)
            if [[ $1 == v2.* || $1 == 2.* ]]; then
                package_name="workspace-preview-borders"
            else
                package_name="workspace-preview-borders-$1"
            fi ;;
    esac
    archive="$work/$repo-$1-$package_name.tar.gz"
    unpacked="${archive%.tar.gz}"
    [[ ! -d $unpacked ]] || return 0
    if [[ -n $manifest ]]; then
        digest=$(awk -v name="$package_name.tar.gz" '$2 == name || $2 == "*"name { print $1 }' "$manifest")
        [[ $digest =~ ^[0-9a-f]{64}$ ]] || { fail "Package not listed in GNOME release: $package_name"; return 4; }
    elif [[ -n $metadata ]]; then
        digest=$(python3 - "$metadata" "$package_name.tar.gz" <<'VERIFY'
import json, re, sys
with open(sys.argv[1]) as f:
    release = json.load(f)
assets = [a for a in release["assets"] if a["name"] == sys.argv[2]]
if not assets:
    sys.exit(4)
if len(assets) != 1 or release.get("draft") or release.get("prerelease"):
    raise SystemExit("Expected stable release asset missing")
digest = assets[0].get("digest") or ""
if digest and not re.fullmatch(r"sha256:[a-f0-9]{64}", digest):
    raise SystemExit("Invalid release digest")
print(digest.removeprefix("sha256:"))
VERIFY
        ) || return $?
    fi
    fetch "https://github.com/$owner/monoyou-$repo/releases/download/$1/$package_name.tar.gz" "$archive" || return $?
    if [[ -n $digest && $(sha256sum "$archive" | cut -d' ' -f1) != "$digest" ]]; then
        fail "Checksum mismatch: $package_name"
        return 1
    fi
    if ! validate_archive "$archive"; then fail "Invalid archive: $package_name"; return 1; fi
    mkdir -- "$unpacked" || return 1
    if ! tar -xzf "$archive" --no-same-permissions --no-same-owner -C "$unpacked"; then
        rm -rf -- "$unpacked"
        return 1
    fi
    if [[ $layout == pair || $layout == mode ]]; then
        local root mode_name color_name variant_root
        local -a expected=() actual=()
        if [[ $layout == pair ]]; then
            for mode_name in "${modes[@]}"; do
                color_name=${variant#*-}
                expected+=("MonoYou-${mode_name^}-${color_name^}")
            done
        else
            mode_name=${variant%%-*}
            for color_name in "${colors[@]}"; do
                expected+=("MonoYou-${mode_name^}-${color_name^}")
            done
        fi
        # Check the complete archive rather than only the chosen directory.
        mapfile -t actual < <(find "$unpacked" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)
        mapfile -t expected < <(printf '%s\n' "${expected[@]}" | sort)
        if [[ "${actual[*]}" != "${expected[*]}" ]]; then
            rm -rf -- "$unpacked"
            fail "Invalid theme archive contents: $package_name"
            return 1
        fi
        for root in "${expected[@]}"; do
            variant_root="$unpacked/$root"
            if ! safe_tree "$variant_root" || ! required "$variant_root/gtk-3.0" gtk3 ||
               ! required "$variant_root/gtk-4.0" gtk4 || ! required "$variant_root/gnome-shell" shell; then
                rm -rf -- "$unpacked"
                fail "Incomplete theme: $root"
                return 1
            fi
        done
    fi
}

begin_transaction() {
    local path
    for path in "$state" "$state/gnome" "$state/shared" "$state/.lock"; do
        if [[ -L $path ]]; then fail "Unexpected symbolic link: $path"; return 1; fi
    done
    mkdir -p -- "$state" || return 1
    exec 8>>"$state/.lock" || return 1
    flock 8 || return 1
    work=$(mktemp -d) || return 1
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' HUP TERM
}

cleanup() {
    rollback
    rm -rf -- "$work"
}

stage() {
    local destination=$1 source=${2:-} temporary
    mkdir -p -- "${destination%/*}" || return 1
    temporary=$(mktemp -d "${destination%/*}/.monoyou.XXXXXXXX") || return 1
    destinations+=("$destination")
    staged+=("$temporary")
    saved+=('')
    if [[ -n $source ]]; then cp -a -- "$source" "$temporary/new" || return 1; fi
}

rollback() {
    local i
    for (( i=${#staged[@]}-1; i>=0; i-- )); do
        if [[ ${committed[i]:-} == yes && ! -e ${staged[i]}/new && ! -L ${staged[i]}/new ]]; then
            rm -rf -- "${destinations[i]}"
        fi
        if [[ -n ${saved[i]} ]] && exists "${saved[i]}"; then
            if ! mv -T -- "${saved[i]}" "${destinations[i]}"; then
                warn "Could not restore ${destinations[i]}. Backup: ${saved[i]}"
                continue
            fi
        fi
        rm -rf -- "${staged[i]}"
    done
    destinations=() staged=() saved=() committed=()
}

commit() {
    local i
    for i in "${!staged[@]}"; do
        if exists "${destinations[i]}"; then
            saved[i]=${staged[i]}/old
            mv -T -- "${destinations[i]}" "${saved[i]}" || return 1
        fi
        if exists "${staged[i]}/new"; then
            committed[i]=yes
            mv -T -- "${staged[i]}/new" "${destinations[i]}" || return 1
        fi
    done
    # All entries are committed. From here the old copies are disposable.
    saved=() committed=()
    for i in "${!staged[@]}"; do rm -rf -- "${staged[i]}"; done
    destinations=() staged=()
}

# Record archive ownership so files added later inside a managed theme survive
# replacement and removal. NUL separators also support local names with spaces.
stage_component_tree() {
    local destination=$1 source=$2 manifest=$3 item relative candidate parent
    local -A owned=()
    if [[ -n $source ]]; then
        stage "$destination" "$source" || return 1
    else
        stage "$destination" || return 1
    fi
    candidate=${staged[-1]}/new
    if [[ -f $manifest && ! -L $manifest && -d $destination && ! -L $destination ]]; then
        while IFS= read -r -d '' item; do owned[$item]=1; done < "$manifest"
        find "$destination" -mindepth 1 -print0 > "$work/local-entries" || return 1
        while IFS= read -r -d '' item; do
            relative=${item#"$destination"/}
            if [[ ${owned[$relative]+owned} ]]; then continue; fi
            parent=$relative
            while [[ $parent == */* ]]; do
                parent=${parent%/*}
                if [[ -L $candidate/$parent ]]; then
                    fail "Package conflicts with a local path: $item"
                    return 1
                fi
            done
            if [[ -d $item && ! -L $item ]]; then
                if exists "$candidate/$relative" && [[ ! -d $candidate/$relative || -L $candidate/$relative ]]; then
                    fail "Package conflicts with a local directory: $item"
                    return 1
                fi
                mkdir -p -- "$candidate/$relative" || return 1
            else
                if exists "$candidate/$relative"; then
                    fail "Package conflicts with a local file: $item"
                    return 1
                fi
                parent=$candidate
                if [[ $relative == */* ]]; then parent+=/${relative%/*}; fi
                mkdir -p -- "$parent" || return 1
                cp -a -- "$item" "$candidate/$relative" || return 1
            fi
        done < "$work/local-entries"
    fi
    if [[ -n $source ]]; then
        find "$source" -mindepth 1 -printf '%P\0' > "$work/manifest" || return 1
        stage "$manifest" "$work/manifest"
    elif [[ -f $manifest ]]; then
        stage "$manifest"
    fi
}

registry_stage() {
    local registry=$1
    write_state "$registry" "$work/installed.json" &&
        stage "$state/$registry/installed.json" "$work/installed.json"
}

override_root=$config/gtk-4.0
override_state=$state/gnome/libadwaita
original=$state/gnome/backups/libadwaita
override_files=(gtk.css gtk-dark.css monoyou-assets)

override_stage() {
    local source=$1 selected=$2 file
    if [[ -L $override_root || ( -e $override_root && ! -d $override_root ) ]]; then
        fail "Invalid GTK configuration directory: $override_root"
        return 1
    fi
    required "$source" gtk4 && safe_tree "$source" && safe_tree "$source/assets" || { fail 'GTK 4 theme is missing or invalid.'; return 1; }
    if [[ ! -f $override_state ]]; then
        if exists "$original"; then
            fail "Original backup already exists: $original"
            return 1
        fi
        mkdir -- "$work/original" || return 1
        for file in "${override_files[@]}"; do
            if exists "$override_root/$file"; then
                cp -a -- "$override_root/$file" "$work/original/" || return 1
            fi
        done
        stage "$original" "$work/original" || return 1
    elif [[ ! -d $original || -L $original ]]; then
        fail "Original backup is unavailable: $original"
        return 1
    fi
    mkdir -p -- "$work/override" || return 1
    sed -E "s|(url\\([\"']?)assets/|\\1monoyou-assets/|g" "$source/gtk.css" > "$work/override/gtk.css" || return 1
    ln -sf gtk.css "$work/override/gtk-dark.css" || return 1
    stage "$override_root/gtk.css" "$work/override/gtk.css" &&
        stage "$override_root/gtk-dark.css" "$work/override/gtk-dark.css" &&
        stage "$override_root/monoyou-assets" "$source/assets" || return 1
    printf '%s\n' "$selected" > "$work/override-variant" &&
        stage "$override_state" "$work/override-variant"
}

restore_override() {
    local file
    [[ -f $override_state ]] || { fail 'No managed libadwaita override.'; return 1; }
    [[ -d $original && ! -L $original && ! -L $override_root ]] ||
        { fail 'Cannot safely restore the original GTK configuration.'; return 1; }
    for file in "${override_files[@]}"; do
        if exists "$original/$file"; then
            stage "$override_root/$file" "$original/$file" || return 1
        else
            stage "$override_root/$file" || return 1
        fi
    done
    stage "$override_state" && stage "$original" && commit || return 1
    printf 'Restored the original GTK 4 configuration.\n'
}

operate() {
    local action=$1 entry=$2 old tag code source selected registry component_label manifest backup= unmanaged=no
    describe "$entry"
    registry=$group
    manifest="$state/$registry/manifests/$entry"
    component_label=$label
    old=${versions[$id]:-}
    if [[ $kind == gtk || $kind == shell ]] && [[ -L ${path%/*} ]]; then
        fail "Theme directory is a symbolic link: ${path%/*}"
        return 1
    fi
    if [[ $action == uninstall ]]; then
        if [[ -z $old ]]; then fail "$label is not managed."; return 1; fi
        if [[ $kind == gtk && -f $override_state && $(<"$override_state") == "$variant" ]]; then
            fail 'Restore libadwaita or switch its variant before removing this GTK theme.'
            return 1
        fi
        stage_component_tree "$path" '' "$manifest" || return 1
        if [[ $kind == gtk ]]; then
            stage_component_tree "${path%/*}/gtk-3.0" '' "$manifest-gtk3" || return 1
        fi
        unset 'versions[$entry]'
        registry_stage "$registry" && commit || return 1
        printf 'Removed %s.\n' "$component_label"
        return 0
    fi
    if [[ $action != install && -z $old ]] && ! present; then
        fail "$label is not installed."
        return 1
    fi
    if [[ -z $old ]] && present; then
        tty_input
        if ! ask "Replace unmanaged $label and save a backup? [y/N] " no; then return 0; fi
        unmanaged=yes
    fi
    if [[ $action == repair && -n $old ]]; then
        tag=$old
    else
        release "$repo" || return 1
        tag=$latest
        if [[ -n $old ]] && ! newer "$tag" "$old"; then
            if healthy || [[ $action == update ]]; then
                if newer "$old" "$tag"; then
                    printf '%s (%s) is newer than the latest release (%s).\n' "$label" "$old" "$tag"
                elif healthy; then
                    printf '%s (%s) is already current.\n' "$label" "$old"
                else
                    warn "$label ($old) requires repair."
                fi
                return 0
            fi
            tag=$old
        fi
    fi
    if package "$tag"; then
        :
    else
        code=$?
        if [[ $code == 4 && $action == repair && -n $old ]]; then
            release "$repo" || return 1
            [[ $latest != "$old" ]] || { fail "$label package for $old is unavailable."; return 1; }
            tty_input
            if ! ask "$label $old is unavailable. Install $latest instead? [y/N] " no; then return 0; fi
            tag=$latest
            package "$tag" || { fail "$label package for $tag is unavailable."; return 1; }
        elif [[ $code == 4 ]]; then
            fail "$label package for $tag is unavailable."
            return 1
        else
            return 1
        fi
    fi
    case $kind in
        gtk|shell) source="$unpacked/$theme/${path##*/}" ;;
        folders) source="$unpacked/monoyou-folders-$tag/icons/${path##*/}" ;;
        cursors|semantic) source="$unpacked/cursor-themes/${path##*/}" ;;
        *) source="$unpacked/${path##*/}" ;;
    esac
    if [[ $unmanaged == yes ]]; then
        mkdir -p -- "$state/$registry/backups" || return 1
        backup=$(mktemp -d "$state/$registry/backups/$entry.XXXXXXXX") || return 1
        if present && exists "$path"; then stage "$backup/${path##*/}" "$path" || return 1; fi
        if [[ $kind == gtk ]] && exists "${path%/*}/gtk-3.0"; then
            stage "$backup/gtk-3.0" "${path%/*}/gtk-3.0" || return 1
        fi
    fi
    selected=$variant
    if [[ $kind == gtk ]]; then
        required "${source%/*}/gtk-3.0" gtk3 && safe_tree "${source%/*}/gtk-3.0" &&
            required "$source" gtk4 && safe_tree "$source" ||
            { fail "Invalid GTK theme in $tag."; return 1; }
        stage_component_tree "${path%/*}/gtk-3.0" "${source%/*}/gtk-3.0" "$manifest-gtk3" || return 1
        if [[ -f $override_state && $(<"$override_state") == "$selected" ]]; then
            override_stage "$source" "$selected" || return 1
        fi
    else
        required "$source" "$kind" && safe_tree "$source" ||
            { fail "Invalid $label package in $tag."; return 1; }
    fi
    stage_component_tree "$path" "$source" "$manifest" || return 1
    versions[$entry]=$tag
    registry_stage "$registry" && commit || return 1
    printf 'Installed %s (%s).\n' "$component_label" "$tag"
    if [[ -n $backup ]]; then printf 'Previous files saved to %s.\n' "$backup"; fi
    case $entry in
        folders-*) printf 'Folder icons require Papirus-Dark.\n' ;;
        shell-*) printf 'Applying a Shell theme requires the User Themes extension.\n' ;;
        borders) printf 'Sign out and back into GNOME, then enable Workspace Preview Borders in Extensions.\n' ;;
    esac
}

choose_variant() {
    local answer
    while :; do
        printf 'Select a variant: ' >&9
        IFS= read -r -u 9 answer || exit 1
        case $answer in
            1) selection=cold; return ;;
            2) selection=neutral; return ;;
            3) selection=warm; return ;;
        esac
    done
}

apply_override() {
    local selected=$1
    local name=${selected^}
    if [[ $selected == *-* ]]; then
        local mode=${selected%%-*} color=${selected#*-}
        name="${mode^}-${color^}"
    fi
    # Source builds no longer use the Compact suffix. Keep the legacy release
    # location available for existing installations.
    local theme_dir="$data/themes/MonoYou-$name-Compact"
    if [[ $selected == *-* ]]; then
        theme_dir="$data/themes/MonoYou-$name"
        if [[ ! -e $theme_dir && ! -L $theme_dir ]]; then
            theme_dir="$data/themes/MonoYou-$name-Compact"
        fi
    fi
    local source="$theme_dir/gtk-4.0"
    if [[ -L $theme_dir ]]; then fail "Theme directory is a symbolic link: $theme_dir"; return 1; fi
    override_stage "$source" "$selected" && commit || return 1
    printf 'Applied the %s libadwaita override.\n' "$name"
}

interactive() {
    local selection override=no cursor=cursors failed=0
    local -a extras=()
    tty_input
    printf 'MonoYou GNOME Installer\n\n1) Cold\n2) Neutral\n3) Warm\n' >&9
    choose_variant
    printf '\nSemantic keeps the monochromatic cursors and adds muted colors to their status badges.\n' >&9
    if ask 'Use the Semantic edition for optional cursors? [y/N] ' no; then cursor=semantic; fi

    if ask 'Apply the libadwaita override? [y/N] ' no; then override=yes; fi
    if ask 'Install MonoYou cursors? [y/N] ' no; then extras+=("$cursor-$selection"); fi
    printf '\nMonoYou Folder Icons use Papirus-Dark as a fallback for icons the theme does not include. Install Papirus separately.\n' >&9
    if ask 'Install MonoYou folder icons? [y/N] ' no; then extras+=("folders-$selection"); fi
    if ask 'Install Workspace Preview Borders? [y/N] ' no; then extras+=(borders); fi

    begin_transaction
    load_state
    run_operations install "gtk-$selection" "shell-$selection" || failed=1
    if [[ $override == yes ]] && ! apply_override "$selection"; then
        rollback
        failed=1
    fi
    run_operations install "${extras[@]}" || failed=1
    return "$failed"
}

run_operations() {
    local action=$1 entry failed=0
    shift
    for entry; do
        if [[ " ${ids[*]} " != *" $entry "* || -z $entry ]]; then
            fail "Invalid component: $entry"
            return 1
        fi
        if ! operate "$action" "$entry"; then
            warn "Could not $action $entry."
            rollback
            versions=()
            load_state
            failed=1
        fi
    done
    return "$failed"
}

install_selection() {
    local mode=all family=all override=no profile=full m c
    local -a selection=() selected_modes=() selected_colors=()
    while (( $# )); do
        case $1 in
            -t|--theme) (( $# >= 2 )) || { fail 'Missing theme.'; return 2; }; mode=${2,,}; shift ;;
            -c|--color) (( $# >= 2 )) || { fail 'Missing color.'; return 2; }; family=${2,,}; shift ;;
            --gtk-only) [[ $profile != shell ]] || { fail 'Conflicting component filters.'; return 2; }; profile=gtk ;;
            --shell-only) [[ $profile != gtk ]] || { fail 'Conflicting component filters.'; return 2; }; profile=shell ;;
            -l|--libadwaita) override=yes ;;
            *) fail "Unknown option: $1"; return 2 ;;
        esac
        shift
    done
    case $mode in all) selected_modes=("${modes[@]}");; helius|luna) selected_modes=("$mode");; *) fail "Invalid theme: $mode"; return 2;; esac
    if [[ $family == all ]]; then
        selected_colors=("${colors[@]}")
    elif [[ " ${colors[*]} " == *" $family "* && -n $family && $family != *' '* ]]; then
        selected_colors=("$family")
    else
        fail "Invalid color: $family"; return 2
    fi
    if [[ $override == yes && ( $mode == all || $family == all || $profile == shell ) ]]; then
        warn 'Skipping libadwaita: select one GTK theme and color to enable the override.'
        override=no
    fi
    begin_transaction
    load_state
    # Download and validate each requested archive before changing installed themes.
    for m in "${selected_modes[@]}"; do
        for c in "${selected_colors[@]}"; do
            describe "gtk-$m-$c"
            release gnome && package "$latest" || return 1
            if [[ $profile != shell ]]; then selection+=("gtk-$m-$c"); fi
            if [[ $profile != gtk ]]; then selection+=("shell-$m-$c"); fi
        done
    done
    run_operations install "${selection[@]}" || return 1
    if [[ $override == yes ]]; then apply_override "$mode-$family"; fi
}

main() {
    case ${1:-} in
        ''|-t|--theme|-c|--color|--gtk-only|--shell-only|-l|--libadwaita) install_selection "$@" ;;
        --help|-h)
            printf '%s\n' \
                'MonoYou GNOME Installer' \
                '' \
                'Usage:' \
                '  install.sh [-t|--theme helius|luna|all] [-c|--color COLOR|all]' \
                '             [--gtk-only|--shell-only] [-l|--libadwaita]' \
                '  Default: all 18 GTK and Shell themes; libadwaita is opt-in.' \
                '  install.sh --inventory' \
                '  install.sh --operate ACTION COMPONENT [...]' \
                '  install.sh --override VARIANT|THEME-COLOR|restore' \
                '' \
                'Actions:' \
                '  install, update, repair, uninstall' \
                '' \
                'Components:' \
                '  gtk-VARIANT' \
                '  shell-VARIANT' \
                '  folders-VARIANT' \
                '  cursors-VARIANT' \
                '  semantic-VARIANT' \
                '  borders' \
                '' \
                'Variants:' \
                '  helius-COLOR, luna-COLOR; legacy: cold, neutral, warm' \
                '  Colors: amber, amethyst, cobalt, copper, crimson, lagoon, pine, rose, slate'
            ;;
        --inventory)
            if [[ -f $state/.lock && ! -L $state/.lock ]]; then
                exec 8<"$state/.lock"
                flock -s 8
            fi
            load_state
            inventory ;;
        --operate)
            case ${2:-} in install|update|repair|uninstall) ;; *) fail 'Invalid operation.'; exit 1 ;; esac
            begin_transaction
            load_state
            run_operations "${@:2}" ;;
        --override)
            case ${2:-} in
                cold|neutral|warm|restore) ;;
                helius-*|luna-*)
                    case ${2#*-} in
                        amber|amethyst|cobalt|copper|crimson|lagoon|pine|rose|slate) ;;
                        *) fail 'Invalid override color.'; exit 1 ;;
                    esac ;;
                *) fail 'Invalid override variant.'; exit 1 ;;
            esac
            begin_transaction
            if [[ $2 == restore ]]; then restore_override; else apply_override "$2"; fi ;;
        *) fail 'Unknown option. See --help.' ;;
    esac
}

main "$@"
