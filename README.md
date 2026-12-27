# MonoYou GNOME

Monochromatic GTK 3, GTK 4 and GNOME Shell themes for Helius and Luna. See the [MonoYou website](https://edwardzerov2.github.io/monoyou-colors/) for palettes, previews and the ecosystem.

## Components

| Component | Helius | Luna |
| :--- | :---: | :---: |
| GTK 3 | ✓ | ✓ |
| GTK 4 | ✓ | ✓ |
| GNOME Shell | ✓ | ✓ |
| Libadwaita override (optional) | ✓ | ✓ |
| [Cursors](https://github.com/edwardzerov2/monoyou-cursors) (separate repository) | ✓ | ✓ |
| [Folder icons](https://github.com/edwardzerov2/monoyou-folders) (separate repository) | ✓ | ✓ |

The Workspace Preview Borders extension remains in the source tree but is not included in the paired archives.

## Installation

### From release

Download themes from the [Releases](https://github.com/edwardzerov2/monoyou-gnome/releases/latest) page. The installer supports both family-paired archives and the previous per-mode release packages.

Extract the archive you downloaded into your user theme directory for manual installation. Version 2.0.0 uses family names (for example, `monoyou-gnome-cobalt.tar.gz`); each archive contains both Helius and Luna.

```bash
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/themes"
tar -xzf monoyou-gnome-cobalt.tar.gz -C "${XDG_DATA_HOME:-$HOME/.local/share}/themes"
```

Select GTK themes in GNOME Tweaks. Applying a GNOME Shell theme requires the User Themes extension. Manual extraction and managed installation are separate; do not extract over themes installed by the installer.

### Managed installation

Requires Bash, GNU coreutils/tar, curl, flock and Python 3.

```bash
git clone https://github.com/edwardzerov2/monoyou-gnome.git
cd monoyou-gnome
bash install.sh -c cobalt
```

The installer discovers the current stable release through GitHub's download link, verifies its checksum manifest, and downloads one archive per selected color. It also supports older releases using their release metadata. Omit filters to install all 18 themes. Use `-t helius` or `-t luna` for one mode, and `--gtk-only` or `--shell-only` to install only that component.

```bash
bash install.sh -t luna -c cobalt --gtk-only -l
bash install.sh --override restore
bash install.sh --inventory
bash install.sh --operate uninstall gtk-luna-cobalt shell-luna-cobalt
```

The optional libadwaita override requires a single GTK mode and family. The original GTK 4 configuration is backed up and can be restored. Managed components also support `--operate update` and `--operate repair`. Previous release packages, including previously distributed Workspace Preview Borders, remain available when listed in their releases.

### From source

Requires Python 3 and Bash.

```bash
bash setup.sh -c cobalt
python3 build.py --package dist
```

The build produces nine archives, one per color family (for example, `monoyou-gnome-cobalt.tar.gz`), each containing Helius and Luna with GTK 3, GTK 4 and GNOME Shell. Add `-c cobalt` to build only that pair. Use `--directory dist` or `--zip themes.zip` to generate unpacked theme directories or ZIP archives instead. GitHub Actions builds and validates the paired archives.

## Compatibility

GTK 3 and GTK 4 are included. The earlier GNOME Shell release was tested on version 51.1; verify graphical compatibility on your target desktop.

## Credits & License

- **MonoYou GNOME** — Maintained by [edwardzerov2](https://github.com/edwardzerov2).
- **GTK 3 and GTK 4** — Adapted from wrymt's [Darkly GTK](https://github.com/wrymt/darkly-gtk), based on [GTK](https://gitlab.gnome.org/GNOME/gtk/) and [libadwaita](https://gitlab.gnome.org/GNOME/libadwaita).
- **GNOME Shell** — Adapted from vinceliuice's [Orchis](https://github.com/vinceliuice/Orchis-theme); upstream license in [COPYING](src/gnome-shell/COPYING).
