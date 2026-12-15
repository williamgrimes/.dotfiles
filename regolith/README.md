# Regolith settings (Regolith 3 / Ubuntu 26.04, Wayland)

Portable Regolith Wayland desktop settings: sway window-manager overrides, the
`dark-look` / `light-look` looks, the i3status-rs bar, theme scripts, and a few
curated GNOME keys.

The repo is the source of truth. `install.sh` symlinks the portable pieces
into `~/.config/regolith3`, so editing them here takes effect on the next
session reload. Only machine-local files are generated and never committed.

## Layout

```
regolith/
├── install.sh                    # link/render/dconf installer
├── config/
│   ├── Xresources.d/10_user      # stable wm.* / i3xrocks.* keys
│   ├── flags/                    # FTUE flags (tour already seen)
│   ├── looks/{dark,light}-look/root
│   ├── sway/config.d/            # dropdown, theme toggle, media keys, workspaces
│   ├── avizo/config.ini          # themed media-key OSD geometry/timing
│   └── i3status-rust/
│       ├── config.toml.in        # @HOME@ placeholders, rendered on install
│       ├── theme-dark.toml
│       └── theme-light.toml
├── assets/avizo/{dark,light}/    # Ayu-style volume/mic/brightness OSD icons
├── bin/                          # called by repo path, not ~/.local/bin
├── greeter/                      # LightDM greeter sync (optional, sudo)
├── systemd/user/                 # user units
├── dconf/*.ini                   # curated GNOME keys
├── gtk-4.0/gtk.css               # libadwaita accent override
└── wallpapers/{dark,light}-look.jpg
```

Generated on the target, never in git:

- `~/.config/regolith3/Xresources` — machine-local stub: a `#include
  "10_user"`, the `regolith.look.path` and `wm.bar.status_config` paths.
  `regolith-look set` edits this file in place, so it must stay a real file.
- `~/.config/regolith3/i3status-rust/config.toml` — rendered from
  `config.toml.in` with the real `$HOME`.
- `~/.config/regolith3/i3status-rust/theme.toml` — symlink flipped by
  `theme-toggle`.

## Install

On a fresh Regolith install (same Ubuntu release), install the dependencies:

```bash
sudo apt install regolith-look-lascaille ayu-theme papirus-icon-theme \
  fonts-nerd-font-bitstreamverasansmono fonts-font-awesome kitty \
  brightnessctl python3-i3ipc regolith-avizo bluez curl
```

Then clone and import only what you want. Components are:

| Component    | What it does |
|--------------|--------------|
| `xresources` | links `Xresources.d` and writes the local `Xresources` stub |
| `looks`      | links `dark-look` / `light-look` and their wallpapers |
| `sway`       | links the sway `config.d` overrides (dropdown, media keys, workspaces, theme toggle) |
| `flags`      | links the FTUE flags (stops the tour reappearing) |
| `bar`        | links the bar themes and renders `config.toml` |
| `avizo`      | links the themed media-key OSD config |
| `gtk`        | links the libadwaita accent override |
| `dconf`      | loads input-sources, pointer, idle, and power keys |
| `systemd`    | links and enables `kitty-theme-follow.service` |
| `greeter`    | installs the LightDM greeter sync helper (sudo) |

```bash
git clone git@github.com:williamgrimes/.dotfiles.git ~/.dotfiles

~/.dotfiles/regolith/install.sh --list
~/.dotfiles/regolith/install.sh --dry-run --all
~/.dotfiles/regolith/install.sh --all

# or pick:
~/.dotfiles/regolith/install.sh --link xresources looks sway bar
~/.dotfiles/regolith/install.sh --copy flags

# optional pieces
~/.dotfiles/regolith/install.sh --greeter
sudo ~/.dotfiles/regolith/bin/papirus-orange   # orange Papirus folders
```

`--link` (the default) keeps the repo as the source of truth. `--copy`
snapshots a component into place if you want to edit it independently.
Existing paths are moved aside as `<path>.bak-YYYYMMDDHHMMSS`.

Then log out and back in (or `swaymsg reload`), and select a look:

```bash
regolith-look set dark-look     # or light-look
~/.dotfiles/regolith/bin/theme-toggle   # or Super+Shift+D
```

## Scripts

All scripts are run from their repo path; none are installed into
`~/.local/bin`. Configuration files reference them as
`$HOME/.dotfiles/regolith/bin/...`.

- `theme-toggle` — switch look, GTK scheme, bar theme, and greeter.
- `osd-show` — draw the Ayu-themed avizo OSD (picks dark/light palette and icon).
- `volume-step` — volume/mic keys with the themed avizo feedback.
- `brightness-step` — brightness keys with the themed avizo feedback.
- `i3-cycle-workspace` — workspace cycling without wrapping at the ends.
- `i3xrocks-theme-box` — the bar's flat light/dark sun/moon icon.
- `regolith-bar-weather`, `regolith-bar-bluetooth` — custom bar blocks.
- `papirus-folders`, `papirus-orange` — Papirus folder-colour helper.

For interactive use only, you can add the directory to your shell `PATH`:

```fish
fish_add_path ~/.dotfiles/regolith/bin
```

## Deliberately excluded

- `kanshi/` and `monitors.xml` — per-machine display layout.
- X11/i3 session config, i3xrocks blocklet config, and gnome-flashback units —
  this repo targets the Wayland/sway session.
- `Xresources.bak-*`, `*.pre-wayland`, disabled configs.
- Touchpad speed and other device-dependent values.
- LightDM autologin / session choice.

## Notes

- Wallpapers are JPEG conversions (q90, 1920×1072) of the originals.
- Look roots use `~/.dotfiles/...` paths; the Regolith look loader expands
  `~`.
- `theme-toggle` calls the installed `/usr/local/bin/regolith-greeter-theme`
  (installed by `install.sh --greeter`); it silently skips if absent.
