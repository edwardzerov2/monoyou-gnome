# MonoYou GNOME

A minimal monochromatic theme for GTK 3, GTK 4 and GNOME Shell, based on the [MonoYou color system](https://github.com/edwardzerov2/monoyou-colors).

Available in three tonal variants: **Cold**, **Neutral** and **Warm**.

## Design

MonoYou follows a minimal visual language focused on monochromatic colors, subtle borders, rounded corners and visual consistency.

- **Cold** — Cool monochromatic tones.
- **Neutral** — Balanced grayscale tones.
- **Warm** — Warm monochromatic tones.

The design prioritizes simplicity and consistency across desktop environments and applications.

## Previews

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

## Components

| Component | Description | Repository | Status |
|---|---|---|---|
| GTK 3 Theme | Monochromatic GTK 3 application theme. | [Source](src/gtk-3.0/) | Available |
| GTK 4 Theme | Monochromatic GTK 4 application theme. | [Source](src/gtk-4.0/) | Available |
| GNOME Shell Theme | Monochromatic Shell theme with a compact top bar. | [Source](src/gnome-shell/) | Available |
| Libadwaita Override | Optional GTK 4 configuration override. | MonoYou GNOME | Available |
| Workspace Preview Borders | Configurable workspace preview borders and corner radius. | [Source](extensions/workspace-preview-borders@monoyou.local/) | Available |
| Cursor Themes | Original and Semantic cursor themes. | [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors) | Available |
| Folder Icons | Papirus-based monochromatic folder icons. | [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders) | Available |

External components are maintained independently within the MonoYou ecosystem.

## Installation

### Interactive installer

Run the following command in a terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/edwardzerov2/monoyou-gnome/main/install.sh | bash
```

Select your preferred tonal variant.

The installer includes the following core components:

- GTK 3 Theme
- GTK 4 Theme
- GNOME Shell Theme

The following components are optional:

- Libadwaita Override
- Cursor Themes
- Folder Icons
- Workspace Preview Borders

Cursor themes are available in two editions:

- **Original** — Fully monochromatic cursors.
- **Semantic** — Monochromatic cursors with muted colors for status badges.

All tonal components follow the selected variant.

The installer retrieves packages from the latest stable releases of their respective repositories, tracks installed versions, validates archives and supports transactional installation with rollback.

Existing unmanaged installations are backed up before replacement upon confirmation.

#### Requirements

- Bash
- curl
- GNU tar
- gzip
- flock
- Standard Linux utilities

MonoYou Folder Icons use Papirus-Dark as a fallback. Install Papirus separately if needed.

No root privileges are required.

### Manual installation

#### From release

Download the desired packages from the [Releases](https://github.com/edwardzerov2/monoyou-gnome/releases) page and extract their contents into the corresponding directories.

| Component | Default destination |
|---|---|
| GTK and GNOME Shell Themes | `~/.local/share/themes/` |
| Workspace Preview Borders | `~/.local/share/gnome-shell/extensions/` |
| Cursor Themes | `~/.local/share/icons/` |
| Folder Icons | `~/.local/share/icons/` |

Cursor themes and folder icons are distributed through their respective repositories.

#### Local build

Clone the repository:

```bash
git clone https://github.com/edwardzerov2/monoyou-gnome.git
cd monoyou-gnome
```

Build and install all variants:

```bash
bash setup.sh
```

To build and install a specific variant:

```bash
bash setup.sh --theme VARIANT
```

Replace `VARIANT` with `cold`, `neutral`, `warm` or `all`.

Available options:

| Option | Description |
|---|---|
| `-t`, `--theme` | Select a tonal variant. |
| `-l`, `--libadwaita` | Apply the libadwaita override. |
| `--gtk-only` | Build and install GTK without GNOME Shell. |
| `-h`, `--help` | Display available options. |

The libadwaita override requires a single tonal variant.

Local builds require Python 3.9 or newer.

### Applying themes

Open GNOME Tweaks and select the desired theme under **Appearance**.

Available theme names:

- `MonoYou-Cold-Compact`
- `MonoYou-Neutral-Compact`
- `MonoYou-Warm-Compact`

Applying a GNOME Shell theme requires the User Themes extension.

## Component Management

The release installer also provides commands for managing individual components.

Clone the repository or download `install.sh` before running these commands.

| Command | Description |
|---|---|
| `bash install.sh --help` | Display available commands. |
| `bash install.sh --inventory` | Display installed components, versions and health status. |
| `bash install.sh --operate install COMPONENT` | Install a component. |
| `bash install.sh --operate update COMPONENT` | Update a component. |
| `bash install.sh --operate repair COMPONENT` | Repair a component. |
| `bash install.sh --operate uninstall COMPONENT` | Remove a managed component. |
| `bash install.sh --override VARIANT` | Apply the libadwaita override. |
| `bash install.sh --override restore` | Restore the original GTK 4 configuration. |

### Component identifiers

| Component | Identifier |
|---|---|
| GTK 3 and GTK 4 | `gtk-VARIANT` |
| GNOME Shell | `shell-VARIANT` |
| Folder Icons | `folders-VARIANT` |
| Original Cursors | `cursors-VARIANT` |
| Semantic Cursors | `semantic-VARIANT` |
| Workspace Preview Borders | `borders` |

Replace `VARIANT` with `cold`, `neutral` or `warm`.

Multiple components can be managed in a single command:

```bash
bash install.sh --operate update gtk-neutral shell-neutral
```

Updates never automatically downgrade installed components. Repair reinstalls the recorded release and requests confirmation before using a different release if the original package is unavailable.

Managed installations preserve locally added files outside the recorded package paths.

Installation records and backups are stored under `$XDG_STATE_HOME/monoyou/`, which defaults to `~/.local/state/monoyou/`.

## Libadwaita Override

The optional libadwaita override applies the selected GTK 4 theme to libadwaita applications.

The original configuration is backed up before the first application and preserved across updates and variant changes.

To apply an installed variant:

```bash
bash install.sh --override VARIANT
```

To restore the original configuration:

```bash
bash install.sh --override restore
```

The override manages the following entries under `$XDG_CONFIG_HOME/gtk-4.0/`:

- `gtk.css`
- `gtk-dark.css`
- `monoyou-assets`

Flatpak applications may require additional theme access.

## Workspace Preview Borders

An optional GNOME Shell extension designed to complement the MonoYou Shell theme.

The extension provides configurable borders and corner radius for workspace previews in Activities and the app grid.

After installation, sign out and back in, then enable **Workspace Preview Borders** through the Extensions application.

## Development

GTK and GNOME Shell themes are generated from shared templates, assets and color palettes.

| Path | Description |
|---|---|
| [`palettes/`](palettes/) | Tonal palette definitions. |
| [`src/alpha-colors.json`](src/alpha-colors.json) | Shared transparency definitions. |
| [`src/assets/`](src/assets/) | Shared GTK assets. |
| [`src/gtk-3.0/`](src/gtk-3.0/) | GTK 3 theme source. |
| [`src/gtk-4.0/`](src/gtk-4.0/) | GTK 4 theme source. |
| [`src/gnome-shell/`](src/gnome-shell/) | GNOME Shell theme source. |
| [`extensions/`](extensions/) | GNOME Shell extensions. |

Use `setup.sh` to build and test local changes.

Local builds do not contact GitHub. Use separate XDG data and state directories when testing alongside managed releases.

## Compatibility

| Component | Compatibility |
|---|---|
| GTK 3 | GTK 3 applications |
| GTK 4 | GTK 4 applications |
| Libadwaita | Optional GTK 4 override |
| GNOME Shell | Tested on GNOME Shell 51.1 |
| Workspace Preview Borders | GNOME Shell 51 |

Compatibility with other GNOME Shell versions has not been established.

## MonoYou Ecosystem

MonoYou is developed as a collection of independent projects sharing a common design language.

- [MonoYou Colors](https://github.com/edwardzerov2/monoyou-colors)
- [MonoYou Cursors](https://github.com/edwardzerov2/monoyou-cursors)
- [MonoYou Folders](https://github.com/edwardzerov2/monoyou-folders)
- [MonoYou Plasma](https://github.com/edwardzerov2/monoyou-plasma)
- [MonoYou Themes](https://github.com/edwardzerov2/monoyou-themes)

## Credits

- **MonoYou GNOME** — Maintained by [edwardzerov2](https://github.com/edwardzerov2).
- **GTK 3 and GTK 4** — Adapted from wrymt's [Darkly GTK](https://github.com/wrymt/darkly-gtk), based on the original [GTK](https://gitlab.gnome.org/GNOME/gtk/) and [libadwaita](https://gitlab.gnome.org/GNOME/libadwaita) stylesheets.
- **GNOME Shell** — Adapted from vinceliuice's [Orchis](https://github.com/vinceliuice/Orchis-theme), using its compact dark Shell style as the foundation.
- **Folder Icons** — Based on [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme).
- **Cursor Themes** — Based on [Simp1e Adw Dark](https://gitlab.com/cursors/simp1e).

## License

The GNOME Shell upstream license is available in [COPYING](src/gnome-shell/COPYING).
