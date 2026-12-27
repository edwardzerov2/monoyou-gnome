# MonoYou GNOME

![Status](https://img.shields.io/badge/status-work_in_progress-9298A3?labelColor=454A53)

A monochromatic theme for GTK 3, GTK 4 and GNOME Shell, part of the [MonoYou ecosystem](https://edwardzerov2.github.io/monoyou-colors/#apps).

The new color system combines nine color families with two modes: **Helius** (light) and **Luna** (dark). Each component follows the same palette to keep the desktop visually consistent.

Version 2.0 introduces the Helius and Luna palettes. The previous releases remain available.

## Components

This checklist tracks the Helius and Luna variants. ✓ = ready; — = not available yet.

| Component | Repository | Helius | Luna |
| :--- | :--- | :---: | :---: |
| Color palettes | [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors) | ✓ | ✓ |
| GTK 3 Theme | [MonoYou GNOME](src/gtk-3.0/) | ✓ | ✓ |
| GTK 4 Theme | [MonoYou GNOME](src/gtk-4.0/) | ✓ | ✓ |
| GNOME Shell Theme | [MonoYou GNOME](src/gnome-shell/) | ✓ | ✓ |
| Libadwaita Override | [MonoYou GNOME](https://github.com/edwardzerov2/monoyou-gnome) | ✓ | ✓ |
| Workspace Preview Borders | [MonoYou GNOME](extensions/workspace-preview-borders@monoyou.local/) | — | — |
| Cursor Themes | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | — | — |
| Folder Icons | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | — | — |

Workspace Preview Borders is available as a separate, unchanged extension. The extension provides configurable borders and corner radius for workspace previews.

## Previews

<details>
<summary>Previous version (Cold, Neutral and Warm)</summary>

### Cold

![MonoYou Cold preview 1](assets/cold/01.png)

![MonoYou Cold preview 2](assets/cold/02.png)

![MonoYou Cold preview 3](assets/cold/03.png)

### Neutral

![MonoYou Neutral preview 1](assets/neutral/01.png)

![MonoYou Neutral preview 2](assets/neutral/02.png)

![MonoYou Neutral preview 3](assets/neutral/03.png)

### Warm

![MonoYou Warm preview 1](assets/warm/01.png)

![MonoYou Warm preview 2](assets/warm/02.png)

![MonoYou Warm preview 3](assets/warm/03.png)

</details>

## Installation

Download the packaged themes from the [latest release](https://github.com/edwardzerov2/monoyou-gnome/releases/latest), or clone the repository and use the installer:

```bash
bash install.sh
bash install.sh -t luna -c cobalt --gtk-only
bash install.sh -t helius -c all --shell-only
```

The default installs all 18 GTK and GNOME Shell themes. Use `-l` or `--libadwaita` only with a single GTK theme and color; restore the original configuration with `bash install.sh --override restore`. Libadwaita overrides are optional and are not applied to bulk installations.

Workspace Preview Borders is optional: `bash install.sh --operate install borders`. The installer also supports `--inventory` and `--operate update|repair|uninstall COMPONENT` (for example, `gtk-luna-cobalt`).

The release contains two archives (`monoyou-gnome-helius.tar.gz` and `monoyou-gnome-luna.tar.gz`), each with nine GTK 3, GTK 4 and GNOME Shell themes, and `workspace-preview-borders.tar.gz`. Extract theme archives into `~/.local/share/themes/` for manual installation. Release downloads require Bash, GNU coreutils/tar, curl, flock and Python 3.

### Previous version

The packages from the previous color system are available on the [Releases](https://github.com/edwardzerov2/monoyou-gnome/releases) page.

| Component | Default destination |
| :--- | :--- |
| GTK and GNOME Shell Themes | `~/.local/share/themes/` |
| Workspace Preview Borders | `~/.local/share/gnome-shell/extensions/` |
| Cursor Themes and Folder Icons | `~/.local/share/icons/` |

Select the installed themes in GNOME Tweaks. Applying a GNOME Shell theme requires the User Themes extension. For Workspace Preview Borders, sign out and back in, then enable it in the Extensions application. Folder icons require Papirus-Dark as a fallback.

### From source

Clone the repository:

```bash
git clone https://github.com/edwardzerov2/monoyou-gnome.git
cd monoyou-gnome
```

GTK and GNOME Shell themes are generated from shared templates and palette definitions.

```bash
bash setup.sh -t all -c all
python3 build.py -t all -c all --gtk-only --directory generated
python3 build.py --package dist
```

GitHub Actions validates the generator and installer on pushes and pull requests. A manual workflow run or version tag produces downloadable archives.

## Compatibility

GTK 3 and GTK 4 are included. The previous GNOME Shell release was tested on version 51.1; graphical compatibility of the new palettes should be checked on the target desktop. Workspace Preview Borders targets GNOME Shell 51. Compatibility with other GNOME Shell versions has not been established.

## Credits

- **MonoYou GNOME** — Maintained by [edwardzerov2](https://github.com/edwardzerov2).
- **GTK 3 and GTK 4** — Adapted from wrymt's [Darkly GTK](https://github.com/wrymt/darkly-gtk), based on the original [GTK](https://gitlab.gnome.org/GNOME/gtk/) and [libadwaita](https://gitlab.gnome.org/GNOME/libadwaita) stylesheets.
- **GNOME Shell** — Adapted from vinceliuice's [Orchis](https://github.com/vinceliuice/Orchis-theme), using its compact dark Shell style as the foundation.
- **Folder Icons** — Based on [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).
- **Cursor Themes** — Based on [Simp1e Adw Dark](https://gitlab.com/cursors/simp1e).

## License

The GNOME Shell upstream license is available in [COPYING](src/gnome-shell/COPYING).
