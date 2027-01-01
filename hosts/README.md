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
  deadtop/              # linked only where `uname -n` prints deadtop
    .config/kitty/host.conf
    ...
  _<name>/              # leading _ = inert: staged, no hostname matches it
```

The shared files carry **lapputoppu's** values as the baseline. `deadtop/`
(the 1080p laptop) holds its retune: kitty font 12.0, waybar fonts 14px and
battery thresholds 35/25/15, GTK font, VS Code zoom. It started life staged
as `_1080p-laptop/` (`07ffafb`) and was activated by renaming (`bcbf98f`) —
that is the recipe for any new machine: build its overrides in
`hosts/_<name>/` from wherever, then on the new machine, once:

```sh
git pull && git mv "hosts/_<name>" "hosts/$(uname -n)" && ./install.sh
# then commit the rename
```

Mind that deadtop's waybar `config.jsonc`, VS Code `settings.json` and GTK
`settings.ini` are whole-file shadows: a shared edit to those files won't
reach deadtop until its host copy gets the same edit (or is trimmed down to
the hook-file style). `git diff --no-index <shared> <host copy>` shows how
far they've drifted.

Three ways to override, finest first:

1. **Hook files** — the shared configs end by reading an optional host file,
   so a host dir only carries the handful of lines that differ:

   | Program | Host file (under `hosts/<hostname>/`) | Hook in |
   |---|---|---|
   | kitty | `.config/kitty/host.conf` | `kitty.conf` (`globinclude host.conf`) |
   | zsh | `.config/zsh/host.zsh` | `.zshrc` (sourced if present) |
   | git | `.gitconfig.host` | `.gitconfig` (`[include]`, skipped if absent) |
   | Hyprland | `.config/hypr/host.lua` | `hyprland.lua` (`dofile` if present, runs last so it can re-declare anything) |

2. **Dedicated split file** — where the format can include but a host file
   can't override (waybar css: GTK css has no variables, and `@import` must
   precede the rules, so a shared rule would beat an imported host one): the
   divergent values live *only* in a small file of their own — baseline copy
   in the shared package, shadowed whole by a host copy. So far just waybar
   font sizes: `.config/waybar/fonts.css`, `@import`ed by `style.css`.

3. **Whole-file override** — for formats with no include mechanism at all
   (GTK's `settings.ini`, VS Code's `settings.json`) or whose include can't
   express host-beats-shared (waybar `config.jsonc`: duplicate keys resolve
   including-file-first): put the complete file at the same path under
   `hosts/<hostname>/` and it shadows the shared one on that machine only.

Prefer neither when the hardware can identify itself: a monitor rule matched
by `desc:` (see `hyprland.lua`) is inert on the machine that lacks the panel
and needs no host dir at all.

Things that should stay out of the repo entirely (secrets, experiments) can
use the same hook files as plain untracked files in `$HOME` — the hooks don't
care where the file came from, and `install.sh` backs up rather than
overwrites a real file... but then plain `./install.sh` will try to replace it
with the repo's copy if one appears later, so pick one home per file.
