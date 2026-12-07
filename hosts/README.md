# Per-machine overrides

Both laptops share every package in this repo. Anything that must differ
between them lives here, keyed on hostname: `hosts/<hostname>/` mirrors
`$HOME` exactly like a package, and `install.sh` links it **last**, so a file
that exists both in a shared package and under the running machine's host dir
ends up pointing at the host's copy. A machine without a dir here just gets
the shared files. This file itself sits outside any `hosts/<hostname>/`, so
it is never linked.

```
hosts/
  _1080p-laptop/        # leading _ = inert: no hostname matches it (see below)
    .config/kitty/host.conf
  <hostname>/           # linked only where `uname -n` prints <hostname>
    ...
```

The shared files carry **lapputoppu's** values as the baseline; the 1080p
laptop's retune (kitty 11.0, waybar 13px, GTK font, VS Code zoom, battery
thresholds 35/25/15 — from commit `07ffafb`) is staged in `_1080p-laptop/`,
which no hostname matches. **On that laptop, once:**

```sh
git pull && git mv hosts/_1080p-laptop "hosts/$(uname -n)" && ./install.sh
# then commit the rename
```

Until then a pull there shows the baseline sizes. Note its waybar
`config.jsonc`/`style.css` and VS Code `settings.json` are whole-file
shadows: shared edits to those files won't reach that machine until the
host copies are updated too (or trimmed down to the hook-file style).

Two ways to override, finest first:

1. **Hook files** — the shared configs end by reading an optional host file,
   so a host dir only carries the handful of lines that differ:

   | Program | Host file (under `hosts/<hostname>/`) | Hook in |
   |---|---|---|
   | kitty | `.config/kitty/host.conf` | `kitty.conf` (`globinclude host.conf`) |
   | zsh | `.config/zsh/host.zsh` | `.zshrc` (sourced if present) |
   | git | `.gitconfig.host` | `.gitconfig` (`[include]`, skipped if absent) |
   | Hyprland | `.config/hypr/host.lua` | `hyprland.lua` (`dofile` if present, runs last so it can re-declare anything) |

2. **Whole-file override** — for formats with no include mechanism (GTK's
   `settings.ini`, VS Code's `settings.json`, waybar css): put the complete
   file at the same path under `hosts/<hostname>/` and it shadows the shared
   one on that machine only.

Prefer neither when the hardware can identify itself: a monitor rule matched
by `desc:` (see `hyprland.lua`) is inert on the machine that lacks the panel
and needs no host dir at all.

Things that should stay out of the repo entirely (secrets, experiments) can
use the same hook files as plain untracked files in `$HOME` — the hooks don't
care where the file came from, and `install.sh` backs up rather than
overwrites a real file... but then plain `./install.sh` will try to replace it
with the repo's copy if one appears later, so pick one home per file.
