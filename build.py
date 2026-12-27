#!/usr/bin/env python3
"""Build portable MonoYou theme directories and ZIPs from shared templates and palettes."""

import argparse
import fcntl
import gzip
import tarfile
import json
import os
import re
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parent
THEMES = ("helius", "luna")
COLORS = ("amber", "amethyst", "cobalt", "copper", "crimson", "lagoon", "pine", "rose", "slate")
GTK_DIRS = ("gtk-3.0", "gtk-4.0")
SOURCE = ROOT / "src"
TOKEN = re.compile(r"\{\{([a-z0-9_]+)\}\}")


def load_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def render(template, destination, colors):
    css = template.read_text(encoding="utf-8")

    def resolve(match):
        token = match[1]
        if token not in colors:
            raise ValueError(f"{template}: missing palette token: {token}")
        return colors[token]

    destination.write_text(TOKEN.sub(resolve, css), encoding="utf-8")


def build_variant(output, mode, color, gtk_only):
    colors = load_json(ROOT / "palettes" / mode / f"{color}.json")
    variant = f"{mode}-{color}"
    for token, (base, opacity) in load_json(SOURCE / "alpha-colors.json").items():
        shade = colors[base]
        if not re.fullmatch(r"#[0-9a-fA-F]{6}", shade):
            raise ValueError(f"{variant}: invalid hexadecimal color for {base}: {shade}")
        red, green, blue = (int(shade[i:i + 2], 16) for i in (1, 3, 5))
        colors[token] = f"rgba({red}, {green}, {blue}, {opacity})"

    theme = output / f"MonoYou-{mode.title()}-{color.title()}"
    for toolkit in GTK_DIRS:
        destination = theme / toolkit
        template = SOURCE / toolkit / "gtk.css"
        shutil.copytree(SOURCE / "assets", destination / "assets")
        if toolkit == "gtk-3.0":
            modes = load_json(SOURCE / toolkit / "modes.json")
            render(template, destination / "gtk.css", colors | modes["dark" if mode == "luna" else "default"])
            shutil.copyfile(destination / "gtk.css", destination / "gtk-dark.css")
        else:
            render(template, destination / "gtk.css", colors)
            shutil.copyfile(destination / "gtk.css", destination / "gtk-dark.css")

    if not gtk_only:
        shell = SOURCE / "gnome-shell"
        destination = theme / "gnome-shell"
        shutil.copytree(shell, destination, ignore=shutil.ignore_patterns("*.css"))
        for template in sorted(shell.glob("*.css")):
            render(template, destination / template.name, colors)


def xdg_path(variable, default):
    path = Path(os.environ.get(variable, ""))
    return path if path.is_absolute() else Path.home() / default


def install_local(stage, gtk_only):
    target = xdg_path("XDG_DATA_HOME", ".local/share") / "themes"
    state = xdg_path("XDG_STATE_HOME", ".local/state") / "monoyou"
    lock = state / ".lock"
    if state.is_symlink() or lock.is_symlink():
        raise ValueError(f"Invalid MonoYou state directory: {state}")
    state.mkdir(parents=True, exist_ok=True)
    with lock.open("a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        registry = state / "gnome/installed.json"
        tracked = load_json(registry) if registry.exists() else {}
        kinds = ("gtk",) if gtk_only else ("gtk", "shell")
        for source in stage.iterdir():
            variant = source.name.removeprefix("MonoYou-").lower()
            if any(f"{kind}-{variant}" in tracked for kind in kinds):
                raise ValueError(
                    f"{source.name} is managed by the release installer. "
                    "Use separate XDG data and state directories for local builds."
                )
            if (target / source.name / ".monoyou-version").is_file():
                raise ValueError(f"{source.name} has a release version marker.")
        install_themes(stage, target)
    return target


def install_themes(stage, target):
    target.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".monoyou-local-", dir=target) as temp:
        staging = Path(temp)
        replacements = []
        for source in sorted(stage.iterdir()):
            destination = target / source.name
            if destination.is_symlink() or (destination.exists() and not destination.is_dir()):
                raise ValueError(f"Invalid theme directory: {destination}")
            candidate = staging / source.name
            if destination.exists():
                shutil.copytree(destination, candidate, symlinks=True)
            else:
                candidate.mkdir()
            for component in source.iterdir():
                subtree = candidate / component.name
                if subtree.is_symlink() or subtree.is_file():
                    subtree.unlink()
                elif subtree.exists():
                    shutil.rmtree(subtree)
                shutil.copytree(component, subtree, symlinks=True)
            replacements.append((destination, candidate, candidate.with_suffix(".previous")))

        applied = []
        try:
            for destination, candidate, previous in replacements:
                if destination.exists():
                    destination.rename(previous)
                applied.append((destination, candidate, previous))
                candidate.rename(destination)
        except BaseException:
            for destination, candidate, previous in reversed(applied):
                if not candidate.exists():
                    destination.rename(candidate)
                if previous.exists():
                    previous.rename(destination)
            raise


def write_archive(destination, roots):
    with destination.open("wb") as raw:
        with gzip.GzipFile(filename="", mode="wb", fileobj=raw, mtime=0) as compressed:
            with tarfile.open(fileobj=compressed, mode="w") as archive:
                for root in sorted(roots):
                    for path in [root, *sorted(root.rglob("*"))]:
                        if path.is_symlink() or not (path.is_dir() or path.is_file()):
                            raise ValueError(f"Unsupported archive entry: {path}")
                        info = archive.gettarinfo(str(path), str(Path(root.name) / path.relative_to(root)))
                        info.uid = info.gid = 0
                        info.uname = info.gname = ""
                        info.mtime = 0
                        info.mode = 0o755 if path.is_dir() else 0o644
                        if path.is_file():
                            with path.open("rb") as content:
                                archive.addfile(info, content)
                        else:
                            archive.addfile(info)


def package_all(output):
    output.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".monoyou-package-", dir=output) as temp:
        work = Path(temp)
        for mode in THEMES:
            stage = work / mode
            stage.mkdir()
            for color in COLORS:
                build_variant(stage, mode, color, False)
            write_archive(work / f"monoyou-gnome-{mode}.tar.gz", list(stage.iterdir()))
        extension = ROOT / "extensions" / "workspace-preview-borders@monoyou.local"
        write_archive(work / "workspace-preview-borders.tar.gz", [extension])
        for archive in sorted(work.glob("*.tar.gz")):
            archive.replace(output / archive.name)
    return output


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-t", "--theme", type=str.lower, choices=(*THEMES, "all"), default="all",
                        help="Select a theme mode (default: all).")
    parser.add_argument("-c", "--color", type=str.lower, choices=(*COLORS, "all"), default="all",
                        help="Select a color family (default: all).")
    parser.add_argument("--gtk-only", action="store_true")
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--package", type=Path, metavar="DIR", help="Create the three release archives.")
    target.add_argument("--zip", type=Path, metavar="FILE")
    target.add_argument("--directory", type=Path, metavar="DIR")
    target.add_argument("--install", action="store_true", help="Install the build into the user theme directory.")
    args = parser.parse_args()
    if args.package:
        if args.theme != "all" or args.color != "all" or args.gtk_only:
            parser.error("--package requires all themes, all colors and both GTK and Shell.")
        print(package_all(args.package.absolute()))
        return
    themes = THEMES if args.theme == "all" else (args.theme,)
    colors = COLORS if args.color == "all" else (args.color,)
    destination = None if args.install else (args.zip or args.directory).absolute()
    if destination:
        destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".monoyou-build-", dir=destination.parent if destination else None) as temp:
        stage = Path(temp) / "themes"
        stage.mkdir()
        for mode in themes:
            for color in colors:
                build_variant(stage, mode, color, args.gtk_only)
        if args.install:
            destination = install_local(stage, args.gtk_only)
        elif args.zip:
            archive = Path(temp) / "build.zip"
            with ZipFile(archive, "w", ZIP_DEFLATED) as bundle:
                for path in sorted(stage.rglob("*")):
                    if path.is_file():
                        bundle.write(path, path.relative_to(stage))
            archive.replace(destination)
        else:
            if destination.exists() or destination.is_symlink():
                parser.error(f"Output directory already exists: {destination}")
            stage.rename(destination)
    print(destination)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as exc:
        raise SystemExit(f"Error: {exc}")
