# MonoYou GNOME

Monochromatic GTK 3, GTK 4 and GNOME Shell themes for Helius and Luna. See the [MonoYou website](https://edwardzerov2.github.io/monoyou-colors/) for palettes and the ecosystem.

## Components

| Component | Repository | Helius | Luna |
| :--- | :--- | :---: | :---: |
| Color palettes | [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors) | ✓ | ✓ |
| GTK 3 Theme | [MonoYou GNOME](src/gtk-3.0/) | ✓ | ✓ |
| GTK 4 Theme | [MonoYou GNOME](src/gtk-4.0/) | ✓ | ✓ |
| GNOME Shell Theme | [MonoYou GNOME](src/gnome-shell/) | ✓ | ✓ |
| Libadwaita Override | [MonoYou GNOME](install.sh) | ✓ | ✓ |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | ✓ | ✓ |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | ✓ | ✓ |

## Installation

### Automatic

Requires Bash, curl, GNU coreutils/tar, flock and Python 3.

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-gnome/main/install.sh | bash
```

Install only a color pair by replacing `bash` with `bash -s -- -c cobalt`. Add `-t helius` or `-t luna` to select one mode. The installer verifies the release checksums before installation. Use `--gtk-only` or `--shell-only` to install individual components. The optional `-l` libadwaita override requires a single GTK mode and color; restore the original with `bash install.sh --override restore` from a local checkout.

### Manual

#### From release

Download your preferred color pair from the [latest release](https://github.com/edwardzerov2/monoyou-gnome/releases/latest). Verify downloaded archives with `sha256sum --ignore-missing -c SHA256SUMS` (download `SHA256SUMS` alongside them).

```bash
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/themes"
tar -xzf monoyou-gnome-cobalt.tar.gz -C "${XDG_DATA_HOME:-$HOME/.local/share}/themes"
```

Select the GTK theme in GNOME Tweaks. Applying a GNOME Shell theme requires the User Themes extension. Manual extraction and managed installation are separate; do not extract over themes installed by the installer.

#### From source

Requires Git, Bash and Python 3.

```bash
git clone https://github.com/edwardzerov2/monoyou-gnome.git
cd monoyou-gnome
bash setup.sh -c cobalt
```

Omit `-c` to install all families. Use `-t helius` or `-t luna` to limit installation to one mode.

GNOME Shell was previously tested on version 51.1; check compatibility with your desktop version.

## Credits & License

- **MonoYou GNOME** — Maintained by [edwardzerov2](https://github.com/edwardzerov2).
- **GTK 3 and GTK 4** — Adapted from wrymt's [Darkly GTK](https://github.com/wrymt/darkly-gtk), based on [GTK](https://gitlab.gnome.org/GNOME/gtk/) and [libadwaita](https://gitlab.gnome.org/GNOME/libadwaita).
- **GNOME Shell** — Adapted from vinceliuice's [Orchis](https://github.com/vinceliuice/Orchis-theme); upstream license in [COPYING](src/gnome-shell/COPYING).
