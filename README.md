# MonoYou GNOME

A minimal monochromatic theme for GTK 3, GTK 4 and GNOME Shell, based on the [MonoYou color system](https://github.com/edwardzerov2/monoyou-colors).

Available in three tonal variants: **Cold**, **Neutral** and **Warm**.

## Previews

### Cold

![Cold](assets/previews/cold.png)

### Neutral

![Neutral](assets/previews/neutral.png)

### Warm

![Warm](assets/previews/warm.png)

## Components

| Component | Description | Repository | Status |
|---|---|---|---|
| [GTK 3 Theme](src/gtk-3.0/) | A minimal monochromatic theme for GTK 3 applications. | MonoYou GNOME | Available |
| [GTK 4 Theme](src/gtk-4.0/) | A minimal monochromatic theme for GTK 4 applications. | MonoYou GNOME | Available |
| Libadwaita Override | An optional GTK 4 configuration override for libadwaita applications. | MonoYou GNOME | Available |
| [GNOME Shell Theme](src/gnome-shell/) | A monochromatic Shell theme with a compact top bar. | MonoYou GNOME | Available |
| [Workspace Preview Borders](extensions/workspace-preview-borders@monoyou.local/) | Configurable borders and corner radius for workspace previews. | MonoYou GNOME | Available |
| Cursor Themes | Monochromatic and semantic cursor themes. | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | Available |
| Folder Icons | Papirus-based monochromatic folder icons. | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | Available |

External components are maintained independently within the MonoYou ecosystem.

## Installation

### Requirements

- Bash
- Python 3.9 or newer
- GNOME Tweaks
- User Themes extension for GNOME Shell customization
- `curl` and `tar` for optional icon and cursor downloads
- Papirus-Dark for MonoYou Folders

### Interactive Installation

Run the installer from the repository:

```sh
./install.sh
```

The installer supports individual variants or all three variants, with options for GTK and Shell, GTK only, or extras only.

Optional extras include MonoYou Folders, MonoYou Cursors and Workspace Preview Borders.

### Manual Options

Build and install all three GTK themes:

```sh
./install.sh --variant all --gtk-only
```

Install Warm with its Shell theme and libadwaita override:

```sh
./install.sh --variant warm --libadwaita warm
```

Install Cold folder icons and both cursor editions:

```sh
./install.sh --variant cold --extras-only --icons --cursors
```

Install the Workspace Preview Borders extension:

```sh
./install.sh --extras-only --extension
```

### Applying the Theme

Open GNOME Tweaks and select the desired variant under **Appearance → Legacy Applications** or **Shell**.

- `MonoYou-Cold-Compact`
- `MonoYou-Neutral-Compact`
- `MonoYou-Warm-Compact`

The Shell theme selector requires the User Themes extension.

### Libadwaita

The optional libadwaita override applies the selected palette to the user's GTK 4 configuration.

When replacing an existing configuration, the installer creates a backup and prints its location.

Flatpak applications may require separate theme access.

## Workspace Preview Borders

An optional GNOME Shell extension designed to complement the MonoYou Shell theme.

The extension provides configurable borders and corner radius for workspace previews in Activities and the app grid.

After installation, sign out and back in, then enable Workspace Preview Borders through the Extensions application.

## Build from Source

The GTK and Shell themes are generated from shared templates, assets and color palettes.

Build a release ZIP containing all three variants:

```sh
./build.py --zip dist/MonoYou-GNOME.zip
```

Build only the Neutral GTK theme:

```sh
./build.py --variant neutral --gtk-only --directory dist/neutral-gtk
```

The release ZIP contains ready-to-copy theme directories.

For manual installation, extract the theme directories into:

```text
~/.local/share/themes/
```

Or `$XDG_DATA_HOME/themes/` when using a custom XDG data directory.

## Compatibility

| Component | Compatibility |
|---|---|
| GTK 3 | GTK 3 applications |
| GTK 4 | GTK 4 applications |
| Libadwaita | Optional GTK 4 override |
| GNOME Shell | Tested on GNOME Shell 51.1 |
| Workspace Preview Borders | GNOME Shell 51 |

Compatibility with other GNOME Shell versions has not been established.

## Repository Structure

```text
monoyou-gnome/
├── extensions/
├── palettes/
│   ├── cold.json
│   ├── neutral.json
│   └── warm.json
├── src/
│   ├── assets/
│   ├── gnome-shell/
│   ├── gtk-3.0/
│   ├── gtk-4.0/
│   └── alpha-colors.json
├── build.py
├── install.sh
└── README.md
```

Color palettes are provided in JSON format. The installer and standalone build script use the same theme generator.

## Related Projects

- [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors)
- [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors)
- [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders)
- [MonoYou Plasma](https://github.com/edwardzerov2/monoyou-plasma)
- [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes)

## Credits

- **MonoYou GNOME** — Maintained by edwardzerov2.
- **GTK 3 and GTK 4** — Adapted from wrymt's [Darkly GTK](https://github.com/wrymt/darkly-gtk), based on the original [GTK](https://gitlab.gnome.org/GNOME/gtk/) and [libadwaita](https://gitlab.gnome.org/GNOME/libadwaita) stylesheets.
- **GNOME Shell** — Adapted from vinceliuice's [Orchis](https://github.com/vinceliuice/Orchis-theme), using its compact dark Shell style as the foundation.
- **Folder Icons** — Based on [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).
- **Cursor Themes** — Based on [Simp1e Adw Dark](https://gitlab.com/cursors/simp1e).

## License

The GNOME Shell upstream license is available in [COPYING](src/gnome-shell/COPYING).
