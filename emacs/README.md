# Emacs configuration

A small native Emacs 30 configuration for an Org-mode and Evil workflow.
It replaces the old Prelude setup and lives entirely in this directory.

## Layout

- `init.el` — the complete configuration
- `emacs3.png` — dashboard banner
- `.gitignore` — Emacs runtime state, package installs, and byte-code

`~/.emacs.d` is symlinked to this directory, so Emacs and this repository
share one config tree.

## Install

```sh
# Only if an old ~/.emacs.d exists: move it aside first.
ln -s ~/.dotfiles/emacs ~/.emacs.d
```

Then start Emacs. On first launch `package.el` installs the packages declared
with `use-package`.

## First-run setup

```elisp
M-x all-the-icons-install-fonts
```

This installs the icon fonts used by the dashboard and Dired. It is separate
from Maple Mono NF (the same font kitty uses). If Maple Mono NF is missing,
install it from [Maple Mono releases](https://github.com/subframe7536/maple-font/releases)
(or via your package manager).

`vterm` compiles a native module on first use. This needs `cmake` and
`libtool-bin` available. Run:

```elisp
M-x vterm-module-compile
```

if the automatic build does not happen when you first open a terminal.

`C-c p` starts the `pi` agent and expects `pi` to be on `PATH`.

## Keybindings

| Key | Action |
| --- | --- |
| `C-x C-h` | Dashboard |
| `C-x C-r` | Recent files |
| `C-x C-b` | Ibuffer |
| `C-S-h/l/k/j` | Move between windows |
| `C-S-f1` | Insert Org header skeleton |
| `C-c t` | Fish in vterm |
| `C-c p` | `pi` in vterm |
| `:q` / `:wq` | Kill saved file buffer / save and kill |

Theme selection:

- `C-|` — choose a favourite theme
- `C-M-|` — choose from all themes

## Verify

- `M-x org-agenda` shows the agenda and habit entries.
- Dashboard appears at startup with `emacs3.png`.
- `C-|` opens the theme selector.
- `M-x ibuffer` opens with the `home` filter group.
- Dired shows icons and directories first.
- `C-c t` gives a working fish prompt.
- `C-c p` starts `pi`.
- `*Messages*` is clean after startup.
