# @summary sway, a light tiling Wayland compositor, as an extra login session next to the
#   desktop the machine already has.
#
# It only adds: packages from the distribution and one login session of its own. It never
# changes or removes the existing desktop, and it does not touch any file a package owns.
# Each user's configuration (~/.config/sway and friends) is up to them, not this class.
#
# With ensure => absent it takes back everything it added: its session, its launcher and
# its packages (purged).
#
# Only core resource types (package, file): no dependency on other modules.
# Tested on Ubuntu 26.04 (resolute) with OpenVox 8.
#
# @param ensure
#   present to install, absent to take everything back.
# @param unsupported_gpu
#   Start sway with --unsupported-gpu. Needed with NVIDIA's proprietary driver, which
#   sway refuses to run on otherwise. The session is then called "Sway (NVIDIA)".
# @param environment
#   Extra environment variables for the session, as NAME => value.
# @param extras
#   Install the terminal tools that usually go with it (btop, ranger, fastfetch, cava,
#   tty-clock, cmatrix, pipes-sh).
#
# @example
#   class { 'sway':
#     unsupported_gpu => true,
#   }
class sway (
  Enum['present', 'absent'] $ensure          = 'present',
  Boolean                   $unsupported_gpu = false,
  Hash[String[1], String]   $environment     = {},
  Boolean                   $extras          = true,
) {
  if $facts['os']['family'] != 'Debian' {
    fail("sway: only Debian and Ubuntu are supported, not ${facts['os']['name']}")
  }

  $core = [
    'sway', 'swaybg', 'swaylock', 'swayidle',
    'waybar', 'fuzzel', 'mako-notifier', 'foot',
    'xdg-desktop-portal-wlr', 'slurp', 'wl-clipboard',
    'fonts-jetbrains-mono',
  ]
  $tools = ['btop', 'ranger', 'fastfetch', 'cava', 'tty-clock', 'cmatrix', 'pipes-sh']
  $packages = $extras ? {
    true    => $core + $tools,
    default => $core,
  }

  $launcher = '/usr/local/bin/sway-session'
  $session  = '/usr/share/wayland-sessions/sway-session.desktop'
  $label    = $unsupported_gpu ? {
    true    => 'Sway (NVIDIA)',
    default => 'Sway (Puppet)',
  }
  $flags    = $unsupported_gpu ? {
    true    => ' --unsupported-gpu',
    default => '',
  }

  if $ensure == 'present' {
    package { $packages:
      ensure          => installed,
      install_options => ['--no-install-recommends'],
    }

    file { $launcher:
      ensure  => file,
      owner   => 'root',
      group   => 'root',
      mode    => '0755',
      content => epp('sway/sway-session.epp', {
        'environment' => $environment,
        'flags'       => $flags,
      }),
      require => Package['sway'],
    }

    # Ubuntu's waybar, mako and foot packages enable their user services for every
    # graphical session, GNOME included. sway starts its own bar and notifications
    # from its config, so these would fail under GNOME and double up under sway.
    $wants = '/etc/systemd/user/graphical-session.target.wants'
    file { ["${wants}/waybar.service", "${wants}/mako.service",
            "${wants}/foot-server.service", "${wants}/foot-server.socket"]:
      ensure  => absent,
      require => Package[$packages],
    }

    file { $session:
      ensure  => file,
      owner   => 'root',
      group   => 'root',
      mode    => '0644',
      content => epp('sway/sway-session.desktop.epp', {
        'label'    => $label,
        'launcher' => $launcher,
      }),
      require => File[$launcher],
    }
  } else {
    file { [$session, $launcher]:
      ensure => absent,
    }

    package { $packages:
      ensure  => purged,
      require => File[$session],
    }
  }
}
