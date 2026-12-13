# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  unstable-pkgs,
  ...
}: let
  sharedIds = import ../../shared-ids.nix;
in {
  imports = [
    ./mic-fix.nix # Mic boost fix + optional noise suppression
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  # Zenbook specific
  boot.kernelPackages = pkgs.linuxPackages_latest;
  services.xserver.videoDrivers = ["amdgpu"];
  hardware.amdgpu.initrd.enable = true;

  hardware.graphics.enable = true;

  hardware.bluetooth.enable = true;
  # hardware.bluetooth.powerOnBoot = false;

  services.power-profiles-daemon.enable = false;
  services.tlp = {
    enable = true;
    settings = {
      # TLP defaults to "performance" on AC, which pins the fans at ~6000 RPM even when idle
      PLATFORM_PROFILE_ON_AC = "balanced";
    };
  };
  services.fwupd.enable = true;

  # Zram: optional compressed RAM swap (in addition to swap partition)
  # zramSwap = {
  #   enable = true;
  #   memoryPercent = 50;
  # };

  # Encryption options (enable if disk is encrypted with LUKS)
  boot.initrd.luks.devices."cryptswap".allowDiscards = true; # SSD TRIM
  boot.initrd.luks.devices."cryptroot".allowDiscards = true; # SSD TRIM

  # Blacklist Logitech HID++ driver to prevent boot hang with USB receiver attached
  # Then load it after boot via systemd service for full functionality
  boot.blacklistedKernelModules = ["hid-logitech-hidpp"];
  systemd.services.logitech-hidpp = {
    description = "Load Logitech HID++ driver after boot";
    wantedBy = ["multi-user.target"];
    after = ["systemd-modules-load.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.kmod}/bin/modprobe hid-logitech-hidpp";
      RemainAfterExit = true;
    };
  };
  boot.resumeDevice = "/dev/mapper/cryptswap"; # hibernation
  boot.plymouth.enable = true; # nicer password prompt

  networking.hostName = "zenbook"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  networking.extraHosts = ''
    0.0.0.0 reddit.com
    0.0.0.0 www.reddit.com
    0.0.0.0 old.reddit.com
    0.0.0.0 i.redd.it
    0.0.0.0 v.redd.it
  '';

  # Local filtering DNS resolver (ads + malware/phishing threat feeds).
  services.blocky = {
    enable = true;
    settings = {
      ports.dns = "127.0.0.1:53";
      # REST API for runtime control (e.g. `blocky blocking disable --duration 5m`).
      ports.http = "127.0.0.1:4000";

      # force IPv4 for upstreams and blocklist downloads
      connectIPVersion = "v4";

      # Plain-IP resolver used only to bootstrap the DoH upstream hostnames,
      # since the system's own DNS now points at blocky.
      bootstrapDns = [
        {
          upstream = "https://one.one.one.one/dns-query";
          ips = ["1.1.1.1" "1.0.0.1"];
        }
      ];

      upstreams.groups.default = [
        "https://one.one.one.one/dns-query"
        "https://dns.quad9.net/dns-query"
      ];

      blocking = {
        blockType = "zeroIp";
        # Serve immediately on boot; refresh lists in the background so a
        # failed download can't block startup.
        loading = {
          strategy = "fast";
          downloads = {
            timeout = "60s";
            attempts = 3;
          };
        };
        denylists = {
          ads = [
            "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/pro.txt"
            "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"
          ];
          threat = [
            "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/hosts/tif.txt"
            "https://phishing.army/download/phishing_army_blocklist_extended.txt"
          ];
        };
        clientGroupsBlock.default = ["ads" "threat"];
      };

      caching = {
        minTime = "5m";
        maxTime = "30m";
        prefetching = true;
      };

      # Don't log every DNS query to the journal.
      queryLog.type = "none";
    };
  };

  # Route system DNS through blocky and stop NetworkManager from overriding
  # it with DHCP-provided servers.
  networking.nameservers = ["127.0.0.1"];
  networking.networkmanager.dns = "none";

  # Set your time zone.
  time.timeZone = "Australia/Melbourne";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_AU.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_AU.UTF-8";
    LC_IDENTIFICATION = "en_AU.UTF-8";
    LC_MEASUREMENT = "en_AU.UTF-8";
    LC_MONETARY = "en_AU.UTF-8";
    LC_NAME = "en_AU.UTF-8";
    LC_NUMERIC = "en_AU.UTF-8";
    LC_PAPER = "en_AU.UTF-8";
    LC_TELEPHONE = "en_AU.UTF-8";
    LC_TIME = "en_AU.UTF-8";
  };
  # Enable graphical display (GDM + GNOME, runs Wayland by default)
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome = {
    enable = true;
    extraGSettingsOverrides = ''
      [org.gnome.desktop.session]
      idle-delay=600
    '';
  };

  # Niri: scrollable-tiling Wayland compositor, offered as a second session in
  # GDM (gear icon on the password screen). GNOME stays the default/fallback.
  # The module registers the session and wires portals, gnome-keyring, polkit
  # and swaylock's PAM service. User config: home/niri/config.kdl.
  programs.niri.enable = true;

  # NixOS stamps TZDIR=<tzdata store path> onto the niri.service override it
  # generates, and everything launched from niri (fuzzel, terminals, apps)
  # inherits it. Flatpak only recognises /etc/localtime's target when TZDIR is
  # /etc/zoneinfo (the normal login-session value); otherwise it silently
  # starts every app in UTC. Takes effect on the next niri login.
  systemd.user.services.niri.environment.TZDIR = "/etc/zoneinfo";

  # Polkit authentication agent for the niri session: draws the password
  # dialog when a GUI app asks for privileges. Tied to niri.service so it never
  # runs under GNOME, whose shell has its own agent built in.
  # Top bar for the niri session. A unit rather than a niri spawn-at-startup
  # so that it comes back by itself if it crashes or is killed, and its output
  # lands in the journal (`journalctl --user -u waybar`). Config:
  # home/niri/waybar.jsonc; reload it with `pkill -SIGUSR2 waybar`.
  systemd.user.services.waybar = {
    description = "Waybar (niri session)";
    wantedBy = ["niri.service"];
    after = ["niri.service"];
    partOf = ["niri.service"];
    # Keep the session PATH that niri imported into the user manager, so the
    # bar's on-click commands (ghostty, nmtui) resolve.
    enableDefaultPath = false;
    serviceConfig = {
      ExecStart = "${pkgs.waybar}/bin/waybar";
      Restart = "always";
      RestartSec = 2;
    };
  };

  systemd.user.services.polkit-gnome-agent = {
    description = "Polkit authentication agent (niri session)";
    wantedBy = ["niri.service"];
    after = ["niri.service"];
    partOf = ["niri.service"];
    serviceConfig = {
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "au";
    variant = "";
  };

  # Key remapping (kernel-level, works everywhere)
  # this was done to change tab navigation in FF
  # but this broke my custom tab navigation in helix
  # I attempted to map C-tab in helix but terminals don't handle it well.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = ["*"];
      settings = {
        "main" = {
          "j+k" = "esc";
          "shift" = "oneshot(shift)";
          "control" = "oneshot(control)";
          "leftalt" = "oneshot(alt)";
          "rightalt" = "oneshot(altgr)";
          # Caps held = Super (Meta) — the heavily-used PaperWM modifier, now
          # on the home row. Control lives on the physical Left-Ctrl (oneshot
          # above). Replaces the old caps+hjkl tmux window-nav macros, which
          # PaperWM's Super+hjkl now covers (caps held = Super, so same keys).
          "capslock" = "layer(meta)";
          "insert" = "S-insert";
        };
        # "alt+shift" = {
        #   "]" = "C-tab";
        #   "[" = "C-S-tab";
        # };
      };
    };
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  users.groups.devs.gid = sharedIds.devsGid;

  users.users.dennisb = {
    isNormalUser = true;
    uid = sharedIds.dennisbUid;
    description = "dennisb";
    extraGroups = ["networkmanager" "wheel" "podman" "devs" "kvm"];
    shell = pkgs.zsh;
    packages = with pkgs; [
      # managed by home-manager
    ];
  };

  # devvm: the headless QEMU dev VM, started with the host. It is a user unit
  # of dennisb (the VM disk and SSH forward are his), and lingering starts his
  # user manager at boot instead of at first login, so the VM is up before
  # anyone logs in and survives logging out. It runs the VM last built with
  # `just vm-build` (the repo's ./result link) and is skipped if that is
  # missing. Stop it from inside the guest (`sudo poweroff`): stopping the unit
  # kills QEMU without a guest shutdown.
  users.users.dennisb.linger = true;
  systemd.user.services.devvm = {
    description = "devvm (headless QEMU dev VM)";
    wantedBy = ["default.target"];
    unitConfig = {
      ConditionUser = "dennisb";
      ConditionPathExists = "/home/shared/projects/nixos-config/result/bin/run-devvm-vm";
    };
    environment.QEMU_OPTS = "-display none";
    serviceConfig = {
      WorkingDirectory = "/home/shared/projects/nixos-config";
      ExecStart = "/home/shared/projects/nixos-config/result/bin/run-devvm-vm";
    };
  };

  users.users.coder = {
    isNormalUser = true;
    description = "coder";
    extraGroups = ["devs" "podman"];
  };

  programs.zsh.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim
    curl
    wget
    keyd
    ghostty
    blocky # CLI for runtime control of the blocky DNS service (blocking disable/enable)
    # Log in to captive-portal wifi; temporarily bypasses blocky DNS. See the script.
    (writeShellApplication {
      name = "captive-login";
      text = builtins.readFile ./captive-login.sh;
    })
    # Session picker for devvm terminals (niri Mod+Alt+G). See the script.
    (writeShellApplication {
      name = "devvm-term";
      runtimeInputs = [openssh fuzzel libnotify ghostty gawk];
      text = builtins.readFile ./devvm-term.sh;
    })
    # Opens the login layout in niri (Brave profiles and a devvm terminal on
    # named workspaces).
    (writeShellApplication {
      name = "niri-startup-layout";
      runtimeInputs = [jq coreutils ghostty just openssh libnotify];
      text = builtins.readFile ./niri-startup-layout.sh;
    })
    ripgrep
    fd
    wl-clipboard
    alsa-utils # for mic/audio control

    # niri session companions (GNOME Shell provides all of this itself)
    xwayland-satellite # X11 apps; niri starts it on demand when it's on PATH
    fuzzel # app launcher
    waybar # top bar: workspaces, window title, clock, battery
    mako # notification daemon
    swaylock # screen locker
    swayidle # lock on idle / before suspend
    brightnessctl # brightness keys
    playerctl # media keys

    # containers
    dive
    podman-tui
    docker-compose

    sqlite
    bubblewrap

    # VM hosting
    qemu_kvm

    man-pages
    man-pages-posix
  ];
  documentation.dev.enable = true;

  fonts.packages = with pkgs; [
    pkgs.nerd-fonts._0xproto
    pkgs.nerd-fonts.droid-sans-mono
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  services.openssh.enable = false;
  # SSH hardening (if enabled)
  # services.openssh.settings = {
  #   PasswordAuthentication = false;
  #   PermitRootLogin = "no";
  #   KbdInteractiveAuthentication = false;
  # };

  networking.nftables.enable = true;

  # Open ports in the firewall.
  networking.firewall.allowedTCPPorts = [53317]; # LocalSend
  networking.firewall.allowedUDPPorts = [53317]; # LocalSend
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?

  services.timesyncd.enable = true;
  virtualisation.containers.enable = true;
  virtualisation.podman = {
    enable = true;

    # Create a `docker` alias for podman, to use it as a drop-in replacement
    dockerCompat = true;

    # Required for containers under podman-compose to be able to talk to each other.
    defaultNetwork.settings = {
      dns_enabled = true;
      ipv6_enabled = true;
    };
  };

  #console.font = "Lat2-Terminus16";
  console = {
    font = "ter-v32n";
    packages = [pkgs.terminus_font];
  };
  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 1w";
    };
  };
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      glibc
      zlib
      openssl
    ];
  };

  services.libinput = {
    enable = true;
    touchpad = {
      disableWhileTyping = true;
      tapping = true;
    };
  };
  services.flatpak.enable = true;
}
