# dotfiles — lapputoppu

The dotfiles for my riced Arch Linux setup. Catppuccin Mocha everywhere, in two
dark themes that differ only in undertone — see [Themes](#themes).

| | |
|---|---|
| WM | [Hyprland](https://hyprland.org/) + hyprpaper (theme-aware wallpaper cycler in `hypr/scripts/`) |
| Themes | `theme` (`bin/`) + palettes in `themes/` — recolours waybar, wofi, the CPU dropdown and window borders, and picks the wallpaper pool |
| Bar | [Waybar](https://github.com/Alexays/Waybar) — frosted islands, per-core CPU dropdown (`waybar/scripts/`) |
| Terminal | kitty — static Catppuccin Mocha (plain upstream neutrals, no undertone re-hue; theme switches don't touch it); the p10k prompt inside it carries the accent |
| Shell | zsh + oh-my-zsh + powerlevel10k (`zsh/.p10k.zsh` is the prompt; the dir segment and prompt char take the theme accent via a generated overlay) + autosuggestions and syntax-highlighting (cloned by `install.sh`) |
| Launcher | wofi — drun menu; rules in `wofi/…/style.base.css`, the real `style.css` is generated per theme |
| Login | [SDDM](https://github.com/sddm/sddm) + [sugar-candy](https://github.com/Kangie/sddm-sugar-candy) theme (`sddm/`, system config — see below) |
| Editor | VS Code — settings in `vscode/`, extensions in `vscode-extensions.txt`, CodeNewRoman Nerd Font in editor + integrated terminal |
| CLI editor | nano — syntax highlighting + interface colours from the theme; the whole `nanorc` is generated (colours + `nano/…/nanorc.base`) |
| Qt/KDE apps | Breeze Dark via `kde/.config/kdeglobals`; Hyprland exports `QT_QPA_PLATFORMTHEME=kde` |
| Portals | `xdg/` pins the xdg-desktop-portal backends — hyprland for screencast, GTK for file dialogs and dark mode |
| Screenshots | `bin/.local/bin/{snapshot,screenshot}` — full screen (SUPER+P) and drag-to-select (PrtSc, accent-coloured slurp border); both also copy the image to the clipboard |
| Clipboard | wl-clipboard + cliphist — SUPER+H opens the history in a wofi dmenu (`hypr/scripts/clipboard-history.sh`) |
| Airplane mode | the F9 airplane key rfkill-blocks wifi in firmware (deliberately unbound — a compositor bind fights it); right-clicking the wifi module soft-blocks every radio incl. bluetooth. Either way the wifi module (`waybar/scripts/network.sh`) flips to a dimmed ✈ "airplane mode". The F7 display key pops the same mirror/extend menu as the screenshare icon |
| Maintenance | timers: weekly fstrim, paccache pruning the pacman cache to 3 versions per package, reflector refreshing the mirrorlist (`reflector/reflector.conf`, copied to `/etc/xdg/reflector/`) |
| Claude Code | ccstatusline status line + settings |
| Fonts | CodeNewRoman [Nerd Font](https://www.nerdfonts.com/cheat-sheet) for icons, Noto CJK + Color Emoji for Japanese/emoji — `fontconfig/` prefers the JP glyph variants and adds emoji fallback |

## Preview

![waybar](preview_waybar.png)

## Keymap

Every shortcut, waybar click and command in one page ([live, filterable version](https://claude.ai/artifact/2vyJ18nWZM5Vvf9vGbY5Dv)):

![keymap cheat sheet](preview_keymap.png)

## Layout

Every top-level directory is a "package" mirroring its layout relative to `$HOME`
(GNU stow style — `waybar/.config/waybar/config.jsonc` → `~/.config/waybar/config.jsonc`,
`pictures/Pictures/Wallpaper/deer.jpg` → `~/Pictures/Wallpaper/deer.jpg`).

Exception: `sddm/` and `reflector/` hold system config (files under `/etc` and
`/usr/share`), so `install.sh` refuses to symlink them — install them
manually, see below.

`hosts/<hostname>/` is a package too, linked only on the machine it names and
always last, so its files shadow the shared ones — that's where per-machine
differences go (font sizes for one panel, machine-only keybinds). Several
shared configs also read an optional `host.*` file so a host dir can override
a few lines instead of a whole file — see [hosts/README.md](hosts/README.md).

Configs use `$HOME` rather than absolute paths wherever the consumer runs them
through a shell, so nothing here is tied to this username.

## Themes

Six themes, all dark — they differ in undertone and accent, never in
brightness of the UI:

| Theme | UI | Wallpapers (`~/Pictures/Wallpaper/<theme>/`) |
|---|---|---|
| `green` — Green · brighter | Mocha neutrals re-hued to forest green (140°), green accent | admiration, astro_trees, bluebell_forest, deer, flower_nap, forest_folk, forest_path, forest_stream, giraffe_falls, mushrooms, mystic_deer, overgrown_beach, overgrown_dome, pink_ruins, spiral_ruins, walking, waterfall_deer |
| `blue` — Blue · darker | Mocha neutrals re-hued to navy (215°) and 20% darker, blue accent | ashito_hana, ashito_kneeling, astronaut, balcony, berserk, black_hole, cairn_climber, climber, earth_violin, eclipse_field, glowing_sea, gon_killua, mountain, night_deer, shooting_star, spongebob, yani_neko_code |
| `yellow` — Yellow · brighter | re-hued to golden yellow (50°), yellow accent | autumn_road, autumn_ruins, cable_cars, fallout, fellowship, firefly_field, golden_forest, hazmat_supper, lava_cave, night, noon, orange_clouds, skyline, sniper, space, spy_family, sunflowers, sunrise, sunset, waterfall |
| `teal` — Teal · brighter | re-hued to sea green (170°), teal accent | big_moon, cloud, deep_forest, flooded_highway, galaxygirl, glowing_cave, overgrown_tower, poppy_hill, sunflower_cloud, train_crossing |
| `purple` — Purple · dim | re-hued to mauve (267°) and 10% darker, mauve accent | ashito_sunset, crescent_city, galaxy_window, geese_pond, glowing_cloud, glowing_spirit, makima_bar, palm_moon, pink_clouds, pink_sky_hiker, red_string, river_friends, skeleton, tie_crash, van |
| `red` — Red · darker | re-hued to rose red (345°) and 20% darker, red accent | ashito_hands, eva_rubble, frieren, gargantua, luffy, musashi_eclipse, nyc_balance, red_car_camping, red_forest, red_planet_peak, rooftop_dusk, sky_fish, snow_fox, sunset_portrait |

Candidate wallpapers that aren't assigned to a theme yet live in
`pictures/Pictures/Wallpaper/idea/`; rejected ones go to `archived/`
(`wallpaper-review` walks every wallpaper and sorts keep/archive). The
cycler and the picker ignore both — only theme-named folders count —
so move an image into a theme's folder when it has earned its place.

A theme is `themes/.config/themes/<name>.theme` (a palette) plus the
wallpaper folder of the same name. Switching:

- **waybar wallpaper icon** — click opens the picker (current theme's
  wallpapers first, then the others tagged `· <theme>`; picking one of those
  switches theme); right-click switches to the next theme with a random
  wallpaper from it. The icon is tinted with the accent and its tooltip names
  the theme.
- **terminal** — `theme set blue`, `theme next`, `theme` (prints the current
  one), `theme --help` for the rest.

The cycler only rotates wallpapers *within* the current theme; it never
switches theme by itself.

What a switch touches: `~/.config/waybar/theme.css` (imported by waybar's
`style.css`), `~/.config/wofi/style.css` (the palette + `style.base.css` — wofi
loads css as a string, so it can't `@import`),
`~/.config/zsh/p10k-theme.zsh` (p10k accent overlay; open shells re-source it
from a precmd hook in `.zshrc` on their next prompt),
`~/.config/nano/nanorc` (interface colours + `nanorc.base` — nano's `include`
only takes syntax files, so like wofi it gets a complete generated config; new
nanos pick it up), Hyprland's borders (live via `hyprctl eval`;
`hyprland.lua` also reads the theme so a config reload keeps them), and the
saved choice in `~/.local/state/theme/current`. Those generated files are not
in the repo; `install.sh` creates them via `theme apply`.

Not themed: kitty (static Mocha, see above), VS Code (Monokai Vibrant), the
GTK theme (fixed Catppuccin Mocha green — switching it live would mean
restarting GTK apps), and the SDDM greeter, which just shows the current
wallpaper.

**Adding a theme**: copy a `.theme` file, change the colours (the palettes are
Mocha's neutrals converted to HSL, hue replaced, lightness optionally scaled
on the background layers, converted back), and create
`pictures/Pictures/Wallpaper/<name>/`. **Adding a wallpaper**: put it in a
theme's folder under `pictures/Pictures/Wallpaper/` (or in `idea/` while
undecided), commit, and re-run `./install.sh` so it is linked into
`~/Pictures/Wallpaper/`.

## Install (new machine)

```sh
# 1. packages (pacman takes no comments on stdin, hence the grep)
grep -vE '^\s*(#|$)' packages.txt | sudo pacman -S --needed -

# 2. AUR packages — bootstrap yay first if it isn't there:
#    git clone https://aur.archlinux.org/yay-bin.git && cd yay-bin && makepkg -si
grep -vE '^\s*(#|$)' packages-aur.txt | yay -S --needed -

# 3. dotfiles
git clone git@github.com:Alucad0/dotfiles-lapputoppu.git
cd dotfiles-lapputoppu
./install.sh                 # symlink everything
./install.sh -n              # ...or dry-run it first
./install.sh waybar zsh      # ...or just some packages

# 4. services (fstrim: weekly SSD trim; power-profiles-daemon backs the
#    waybar power icon; paccache prunes the pacman cache; reflector
#    refreshes the mirrorlist — copy its config first, see below)
sudo cp reflector/reflector.conf /etc/xdg/reflector/
sudo systemctl enable --now NetworkManager bluetooth sddm power-profiles-daemon fstrim.timer paccache.timer reflector.timer
systemctl --user enable --now wireplumber hyprpolkitagent

# 5. make zsh the login shell
chsh -s /bin/zsh
```

`install.sh` symlinks every file into place and moves anything it would
overwrite to `~/.dotfiles-backup/<timestamp>/`. It also clones oh-my-zsh and
powerlevel10k (with the `zsh` package) and downloads the Catppuccin GTK theme
(with the `gtk` package). No dependencies — but the layout is stow-compatible,
so `stow */` works too if you prefer.

`./uninstall.sh` reverses it: it removes symlinks that point into this repo and
leaves real files and the backups alone. It takes the same package arguments
and `-n`.

Editing a linked file edits the repo copy: `git diff` in the repo shows your
uncommitted tweaks, `git pull` updates both machines. That includes the prompt —
`p10k configure` rewrites `~/.p10k.zsh`, which is `zsh/.p10k.zsh` here.

When a repo file is moved or renamed, `install.sh` also removes the links it
left dangling (only symlinks that point into this repo).

## Manual bits not covered

- **SDDM**: the sddm package itself is in `packages.txt`, but the
  [sugar-candy theme](https://github.com/Kangie/sddm-sugar-candy) is not in the
  repos — install it from the AUR (`sddm-sugar-candy-git`) or clone it into
  `/usr/share/sddm/themes/sugar-candy`. Then copy the configs (root-owned, so
  no symlinks — re-copy after editing):

  ```sh
  sudo cp sddm/sddm.conf.d/zz-sugar-candy.conf /etc/sddm.conf.d/
  sudo cp sddm/themes/sugar-candy/theme.conf /usr/share/sddm/themes/sugar-candy/
  sudo cp sddm/themes/sugar-candy/Components/Input.qml /usr/share/sddm/themes/sugar-candy/Components/
  sudo chown "$USER" /usr/share/sddm/themes/sugar-candy/Backgrounds/current.jpg
  sudo systemctl enable sddm
  ```

  `theme.conf` restyles the theme (blur, cyan accent, `AllowBadUsernames` for
  the lowercase login). `Input.qml` patches two upstream bugs: the last user
  not being prefilled, and the ComboBox rendering a stray first-letter of the
  username behind the user icon (`displayText: ""`).

  The login background is `Backgrounds/current.jpg` — the wallpaper scripts
  (`wallpaper-cycle.sh`, `wallpaper-select.sh`) overwrite it on every wallpaper
  change so the greeter matches the session. That's what the `chown` above is
  for; without it the scripts silently skip the sync.
- **bun** (JS runtime, no node on these machines): `curl -fsSL https://bun.sh/install | bash`,
  then `bun install -g ccstatusline`. The Claude Code status line and the
  `ccstatusline` zsh alias expect it at `~/.bun` / `~/.cache/.bun/bin`.
- **VS Code extensions**: `grep -vE '^\s*(#|$)' vscode-extensions.txt | xargs -n1 code --install-extension`.

## Known gaps

Deliberately not set up yet, listed so they don't get rediscovered as bugs:

- **No notification daemon.** `libnotify` is installed but nothing owns
  `org.freedesktop.Notifications`, so `notify-send` hangs and no app can notify.
  Fix by installing `mako` or `swaync` and autostarting it in `hyprland.lua`.
- **No lock screen or idle handling** (`hyprlock` / `hypridle`) — the laptop
  never locks on lid close or idle, and never suspends on idle.
