#!/usr/bin/env python3
"""Build portable MonoYou theme directories and ZIPs from shared templates and palettes."""

import argparse
import json
import re
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile


ROOT = Path(__file__).resolve().parent
VARIANTS = ("cold", "neutral", "warm")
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
            raise ValueError(f"{template}: token ausente na paleta: {token}")
        return colors[token]

    destination.write_text(TOKEN.sub(resolve, css), encoding="utf-8")


def build_variant(output, variant, gtk_only):
    colors = load_json(ROOT / "palettes" / f"{variant}.json")
    for token, (base, opacity) in load_json(SOURCE / "alpha-colors.json").items():
        shade = colors[base]
        if not re.fullmatch(r"#[0-9a-fA-F]{6}", shade):
            raise ValueError(f"{variant}: valor hexadecimal inválido para {base}: {shade}")
        red, green, blue = (int(shade[i:i + 2], 16) for i in (1, 3, 5))
        colors[token] = f"rgba({red}, {green}, {blue}, {opacity})"

    theme = output / f"MonoYou-{variant.title()}-Compact"
    for toolkit in GTK_DIRS:
        destination = theme / toolkit
        template = SOURCE / toolkit / "gtk.css"
        shutil.copytree(SOURCE / "assets", destination / "assets")
        if toolkit == "gtk-3.0":
            modes = load_json(SOURCE / toolkit / "modes.json")
            render(template, destination / "gtk.css", colors | modes["default"])
            render(template, destination / "gtk-dark.css", colors | modes["dark"])
        else:
            render(template, destination / "gtk.css", colors)
            shutil.copyfile(destination / "gtk.css", destination / "gtk-dark.css")

    if not gtk_only:
        shell = SOURCE / "gnome-shell"
        destination = theme / "gnome-shell"
        shutil.copytree(shell, destination, ignore=shutil.ignore_patterns("*.css"))
        for template in sorted(shell.glob("*.css")):
            render(template, destination / template.name, colors)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--variant", choices=(*VARIANTS, "all"), default="all")
    parser.add_argument("--gtk-only", action="store_true")
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--zip", type=Path, metavar="ARQUIVO")
    target.add_argument("--directory", type=Path, metavar="PASTA")
    args = parser.parse_args()
    variants = VARIANTS if args.variant == "all" else (args.variant,)
    destination = (args.zip or args.directory).absolute()
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix=".monoyou-build-", dir=destination.parent) as temp:
        stage = Path(temp) / "themes"
        stage.mkdir()
        for variant in variants:
            build_variant(stage, variant, args.gtk_only)
        if args.zip:
            archive = Path(temp) / "build.zip"
            with ZipFile(archive, "w", ZIP_DEFLATED) as bundle:
                for path in sorted(stage.rglob("*")):
                    if path.is_file():
                        bundle.write(path, path.relative_to(stage))
            archive.replace(destination)
        else:
            if destination.exists() or destination.is_symlink():
                parser.error(f"A pasta de saída já existe: {destination}")
            stage.rename(destination)
    print(destination)


if __name__ == "__main__":
    main()
