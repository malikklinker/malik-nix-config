# Greeter notes — 2026-10-18 (updated 2026-12-09)

## Current configurations

- **`obsidian`**: Uses **`greetd` + minimal Hyprland + Quickshell** (`modules/obsidian/greeter-quickshell.nix`, `modules/obsidian/greeter/shell.qml`), launching `uwsm start -- hyprland-uwsm.desktop` (with `Hyprland` selectable as a secondary session).
  - Reuses the exact same Aquamarine >= 0.15 / `AQ_DRM_DEVICES=/dev/dri/amd-igpu` compositor stack already proven on the HX 370 OLED panel, avoiding KWin/Qt SDDM overhead or a separate wlroots (`cage`) DRM path.
  - Pre-blurs the active Obsidian wallpaper at build time (`imagemagick`) and renders a frosted OLED Dynamic Island (theme badge, clock, battery %, session selector, Sleep/Restart/Power with confirmation) and login card matching `home/obsidian/quickshell/` and `home/obsidian/hyprlock.nix`.
  - Ships `obsidian-greeter-preview` to preview the greeter live inside a running session (`Esc` or "Close Preview" exits).
  - Keeps `console.colors` mapped to the active Obsidian OLED palette for early boot / TTY fallback; `modules/obsidian/greeter-tuigreet.nix` remains available as a minimal TUI fallback.
- **`zephyrus`**: Keeps **SDDM with KWin on Wayland** (`modules/greeter-sddm.nix`) and the custom `modules/sddm/` theme driven by `zephyrus.mainTheme`. `zephyrus-sddm` remains a compatibility alias.

---

## Historical investigation (SDDM on `zephyrus`)

The Midnight Blue theme replaces Catppuccin as of 2026-11-13. It shares GRUB's
mountain wallpaper and palette, with bundled JetBrains Mono fonts, a large clock,
and a translucent login panel. Its Qt 6 QML sources live in `modules/sddm/`.
The theme is installed in both the system profile and SDDM's extra packages,
alongside Qt SVG and virtual keyboard support. It uses standard Qt Quick Controls
without Plasma's private QML components. The password field is focused initially;
Enter submits, Escape clears it, and Tab navigates the form. Failed authentication
clears the password and shows an error; Caps Lock gets a visible warning.
The session picker offers the installed sessions. Restart and shutdown require
confirmation; sleep follows SDDM's reported capability.

SDDM's `ThemeDir` points directly at the theme's immutable Nix store output.
This avoids stale Qt QML disk caches keyed to the reused `/run/current-system`
URL: Nix normalizes file timestamps, and a local reproduction showed Qt executing
the previous QML even after the source changed. Each theme revision now gets its
own URL. **OS Updates → Preview login screen** can display the installed theme
without logging out; its test window also disables the QML disk cache.

## Why SDDM first

The running installation has an active display-manager service, and its generated
`/etc/sddm.conf.d/00-nixos.conf` selects SDDM, KWin Wayland, and Breeze. This is
direct evidence that this combination can run on the laptop, although it does
not prove it will work with the changed graphics packages. GDM's past success
does not establish that another greeter will work.

SDDM launches the Hyprland Wayland session. Its greeter can use X11 or a
separate Wayland compositor. The greeter uses stable KWin rather than Hyprland,
so displaying the login screen does not require Aquamarine to initialize.
The initial Breeze setup needed `plasma-workspace` in SDDM's `extraPackages`
for its private QML components; Midnight Blue uses standard Qt components instead.
Session remembering is disabled; Hyprland (uwsm-managed) is the default and
the installed Hyprland session entries remain selectable.

Upstream still labels SDDM's Wayland greeter mode experimental. The recommendation
is based on this machine's existing setup, not a blanket claim that Wayland SDDM
is the most reliable choice. It still depends on the kernel, Mesa, DRM devices,
and session handoff working together.

## Alternatives

| Option | Assessment for this machine |
| --- | --- |
| SDDM + KWin + Breeze | First trial: matches the installed greeter stack, uses a different compositor from Hyprland, and has packaged NixOS integration. |
| SDDM on X11 | Useful second trial if KWin greeter startup fails. It can still launch Wayland desktops, but adds an Xorg path and hybrid-GPU selection to troubleshoot. Not enabled in the candidate. |
| ReGreet + Cage | Smaller GTK interface retaining greetd/PAM. Cage is a separate wlroots compositor and avoids Aquamarine, but still introduces another DRM startup path; it is not automatically safer on this panel. |
| ReGreet + Niri | Uses a compositor the user has already run successfully. Needs a separate greeter-only Niri configuration, correct teardown before session launch, and input/login/logout testing. Reasonable alternative if SDDM was among the previously troublesome greeters. |
| GDM | Keep as the known-working fallback if alternatives fail, respecting the preference to avoid it initially. |

ReGreet's documented requirements include D-Bus, AccountsService, GTK, and a
Wayland compositor. Its NixOS module uses D-Bus and Cage by default, including
Cage's VT-switching option. Startup-delay workarounds are documented upstream.
There was a closed keyboard-input report against ReGreet 0.4.0; this is a test
case to cover, not proof that current ReGreet has that bug on this laptop.

## Trial and recovery

Stage the main configuration, including SDDM and Fish, for the next boot:

```sh
sudo nixos-rebuild boot --flake path:/home/malikk/malik-nix-config#zephyrus
```

This installs a boot generation; it does not restart the live login manager.
Reboot when ready, keeping the previous boot generation available in GRUB.
Confirm keyboard input, password failure/success, Hyprland launch, logout back to
SDDM and return from suspend. Start with the internal panel;
then check a connected external monitor.

If the greeter is blank or unresponsive, use Ctrl+Alt+F3 for a console login,
or select the previous generation in GRUB. From the console, collect:

```sh
journalctl -b -u display-manager --no-pager
journalctl -b -k --no-pager
```

For recovery, select the previous working generation in GRUB. Both
flake output names now select SDDM; neither is a text-greeter fallback.
A successful build does not test physical displays or authentication.

## Sources

- [Catppuccin SDDM theme, previews, and configuration](https://github.com/catppuccin/sddm)
- [SDDM display server and session settings](https://github.com/sddm/sddm/blob/develop/data/man/sddm.conf.rst.in)
- [SDDM project](https://github.com/sddm/sddm)
- [ReGreet setup, requirements, Cage/Niri examples, and troubleshooting](https://github.com/rharish101/ReGreet/blob/main/README.md)
- [Cage compositor](https://github.com/cage-kiosk/cage)
- [Closed ReGreet keyboard report](https://github.com/rharish101/ReGreet/issues/164)

NixOS integration was also checked against the local stable SDDM and ReGreet
modules. The main configuration retains the pinned stable kernel/NVIDIA driver
and Mesa; the Hyprland compositor and portal use unstable.
