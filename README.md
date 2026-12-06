# puppet-sway

[sway](https://swaywm.org), a light tiling Wayland compositor, as an extra login session
next to the desktop a machine already has. Packages come from the distribution.

It only adds. The existing desktop (GNOME, for instance) stays as it is and stays the
default session: you pick sway at the login screen when you want it.

## What it does

| Parameter | Default | What |
|---|---|---|
| `ensure` | `present` | `absent` takes back everything this class added. |
| `unsupported_gpu` | `false` | Start sway with `--unsupported-gpu`, needed with NVIDIA's proprietary driver. The session is then called "Sway (NVIDIA)". |
| `environment` | `{}` | Extra environment variables for the session. |
| `extras` | `true` | Terminal tools: btop, ranger, fastfetch, cava, tty-clock, cmatrix, pipes-sh. |

Packages: sway, swaybg, swaylock, swayidle, waybar, fuzzel, mako-notifier, foot,
xdg-desktop-portal-wlr, slurp, wl-clipboard and fonts-jetbrains-mono, all with
`--no-install-recommends`.

`ensure => absent` purges exactly that list, so it must not include anything the machine
had before. That is why grim (screenshots) is left out: Ubuntu's desktop often has it
already. Install it on its own if the machine lacks it.

Ubuntu's waybar, mako and foot packages enable their user services for every graphical
session, GNOME included. This class turns that off (it removes those links from
`/etc/systemd/user/graphical-session.target.wants`): sway starts its bar and notifications
from its own config, and under GNOME they would only fail.

Its own session is `/usr/share/wayland-sessions/sway-session.desktop`, which runs
`/usr/local/bin/sway-session`. The `sway.desktop` that comes with the package is left alone.

## Taking it back

```puppet
class { 'sway':
  ensure => absent,
}
```

Apply once: the session and the launcher go, and the packages are purged. Then remove the
class from the node. Dependencies apt pulled in are left as automatic; `apt autoremove`
takes them.

## What it leaves to the user

The configuration in their home (`~/.config/sway`, `~/.config/waybar`…), and which
session the login screen remembers for them.
