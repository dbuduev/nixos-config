{
  config,
  pkgs,
  unstable-pkgs,
  lib,
  isHeadless ? false,
  ...
}: let
  # spork, pinned via Nix purely for the janet-format binary (it hardcodes its
  # own syspath, so it ignores the writable JANET_PATH set below). Other Janet
  # libs are managed imperatively with `jpm install` into that writable tree.
  janet-spork = pkgs.callPackage ./janet-spork.nix {janet = unstable-pkgs.janet;};
in {
  home.username = "dennisb";
  home.homeDirectory = "/home/dennisb";

  # link the configuration file in current directory to the specified location in home directory
  # home.file.".config/i3/wallpaper.jpg".source = ./wallpaper.jpg;

  # link all files in `./scripts` to `~/.config/i3/scripts`
  # home.file.".config/i3/scripts" = {
  #   source = ./scripts;
  #   recursive = true;   # link recursively
  #   executable = true;  # make all files executable
  # };

  # encode the file content in nix configuration file directly
  # home.file.".xxx".text = ''
  #     xxx
  # '';

  # Packages that should be installed to the user profile.
  home.packages = with pkgs;
    [
      pkg-config
      #      home-manager

      nnn # terminal file manager

      # archives
      zip
      xz
      unzip
      p7zip
      zstd

      # utils
      hurl
      jq
      yq-go
      eza # A modern replacement for ‘ls’
      bat
      glow
      pandoc
      ed
      entr # Run arbitrary commands when files change
      bc # arbitrary precision calculator

      # networking tools
      mtr # A network diagnostic tool
      iperf3
      dnsutils # `dig` + `nslookup`
      ldns # replacement of `dig`, it provide the command `drill`
      aria2 # A lightweight multi-protocol & multi-source command-line download utility
      socat # replacement of openbsd-netcat
      nmap # A utility for network discovery and security auditing
      ipcalc # it is a calculator for the IPv4/v6 addresses

      # misc
      file
      gawk
      gnumake
      gnupg
      gnused
      gnutar
      tree
      which
      graphviz

      # nix related
      #
      alejandra
      manix
      nix-diff
      nix-tree
      nixos-option

      btop # replacement of htop/nmon
      iotop # io monitoring
      iftop # network monitoring

      powertop

      # system call monitoring
      strace # system call monitoring
      ltrace # library call monitoring
      lsof # list open files

      # system tools
      ethtool
      lm_sensors # for `sensors` command
      openssl
      parted
      pciutils # lspci
      sysstat
      topgrade
      usbutils # lsusb

      # dev-tools
      gcc
      glibc.static
      gdb
      lazygit
      clang-tools
      valgrind
      # For Python packages (e.g. requests, numpy), use
      # python3.withPackages (ps: [ ps.requests ]) instead of pip.
      python3

      # image and document rendering
      imagemagick # 'magick' and 'convert' commands
      ghostscript # 'gs' command
      tectonic # LaTeX rendering
      poppler-utils # pdftotext, pdftoppm and friends, for reading PDF documents.
      typst # PDF engine for pandoc (--pdf-engine=typst)
      feh # CLI image viewer

      # Mermaid diagrams
      mermaid-cli # For 'mmdc' command
      # Markdown
      marksman # LSP

      grpcurl # CLI gRPC client
      grpcui # Web-based gRPC client
      tcpdump # Packet capture
      mitmproxy

      nushell
    ]
    ++ lib.optionals (!isHeadless) [
      wireshark # GUI network protocol analyzer
      clipman
      gnome-monitor-config

      keepassxc
      localsend
      zathura # vim-style document viewer (PDF/EPUB via mupdf)
      foliate # GNOME e-book reader

      libnotify # notify-send: desktop notifications from the shell/scripts

      gnomeExtensions.paperwm # scrollable tiling inside GNOME (trial)
    ]
    ++ (with unstable-pkgs; [
      # Python
      basedpyright # LSP: types, completion, navigation
      ruff # LSP + CLI: lint, format, import sorting

      # Go
      gopls
      gops
      gotestsum

      syft

      # Rust
      rustup

      bazelisk

      lldb

      buf
      protobuf

      claude-code
      just

      opentofu
      terraform-ls
      google-cloud-sdk

      janet
      jpm
      janet-spork # janet-format

      nom # RSS reader
    ]);
  programs.git = {
    enable = true;
    lfs.enable = true;
    package = pkgs.git.override {withLibsecret = true;};
    settings = {
      user.name = "Dennis Buduev";
      user.email = "dbuduev@users.noreply.github.com";
      init.defaultBranch = "main";
      credential.helper = "libsecret";
      credential."https://github.com".username = "dbuduev";
      credential.credentialStore = "secretservice";
      safe.directory = ["/home/shared/projects/cerbos-org/infrastructure" "/home/shared/projects/cerbos-org/cerbos"];
      core.excludesfile = "~/.config/git/.gitignore";
      commit.signoff = true;
      commit.gpgsign = false;
      user.signingkey = "21DE77AE25487A67";
      tag.gpgSign = true;
      alias = {
        ci = "commit";
        st = "status";
        df = "diff";
        co = "checkout";
      };
    };
  };

  # GPG for signing git tags; gpg-agent caches the passphrase and uses the
  # GNOME pinentry dialog to prompt for it.
  programs.gpg.enable = true;
  services.gpg-agent = {
    enable = true;
    pinentry.package = pkgs.pinentry-gnome3;
  };

  home.file.".config/git/.gitignore".text = ''
    .envrc
    .helix
    .claude
    CLAUDE.md
    .plans
  '';

  programs.gh = {
    enable = true;
  };

  # starship - an customizable prompt for any shell
  programs.starship = {
    enable = !isHeadless;
    # custom settings
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      aws.disabled = true;
      gcloud.disabled = true;
      golang.disabled = true;
      buf.disabled = true;
      nodejs.disabled = true;
      rust.disabled = true;
      package.disabled = true;
      line_break.disabled = true;
      git_status.disabled = true; # 9p filesystem loop panic + slow
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultCommand = "rg --files";
    defaultOptions = [
      "--layout=reverse"
      "--info=inline"
      "--height=80%"
      "--multi"
      "--preview-window=:hidden"
      "--preview '([[ -f {} ]] && (bat --style=numbers --color=always {} || cat {})) || ([[ -d {} ]] && (tree -C {} | less)) || echo {} 2> /dev/null | head -200'"
      "--bind '?:toggle-preview'"
    ];
  };

  programs.zsh = {
    enable = true;
    autosuggestion.enable = false;
    enableCompletion = false; # managed manually below for faster startup
    completionInit = "";
    enableVteIntegration = true;
    envExtra = ''
      export PATH="$PATH:$HOME/bin:$HOME/.local/bin:$HOME/go/bin:$HOME/.local/share/janet/bin"
      export LESS='-F -g -i -M -R -S -w -X -z-4'
      export EDITOR=vim
      # Writable Janet module tree for imperative `jpm install`. In .zshenv (via
      # envExtra) so every new shell sees it without a re-login, unlike
      # home.sessionVariables which only load once per login session.
      export JANET_PATH="$HOME/.local/share/janet"
    '';
    autocd = true;
    cdpath = ["/home/dennisb/projects"];
    defaultKeymap = "emacs";
    history = {
      expireDuplicatesFirst = true;
      extended = true;
      ignoreDups = true;
      ignoreSpace = true;
      save = 100000;
      size = 100000;
    };

    historySubstringSearch = {
      enable = true;
      searchUpKey = "^[[A";
      searchDownKey = "^[[B";
    };

    syntaxHighlighting = {
      enable = true;
    };
    initContent = let
      zshConfigEarlyInit = lib.mkOrder 500 ''
        # Cached compinit: only regenerate dump once per day
        autoload -Uz compinit
        if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
          compinit
        else
          compinit -C
        fi

        autoload edit-command-line
        zle -N edit-command-line
        bindkey '^x^e' edit-command-line

        function delete-branches() {
          git branch |
            grep --invert-match '\*' |
            cut -c 3- |
            fzf --multi --preview="git log {}" |
            xargs --no-run-if-empty git branch --delete --force
        }

        zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}
        zstyle ':fzf-tab:complete:systemctl-*:*' fzf-preview 'SYSTEMD_COLORS=1 systemctl status $word'
      '';
      zshConfig = lib.mkOrder 1000 ''
        autoload -Uz bracketed-paste-magic
        zle -N bracketed-paste bracketed-paste-magic

        bindkey "$terminfo[kcuu1]" history-substring-search-up
        bindkey "$terminfo[kcud1]" history-substring-search-down

        # Mark shells running inside a zmx session (devvm; never set on the host).
        if [[ -n $ZMX_SESSION ]]; then
          PS1="[$ZMX_SESSION] $PS1"
        fi

      '';
    in
      lib.mkMerge [zshConfigEarlyInit zshConfig];

    shellAliases = {
      k = "kubectl";
      ll = "ls -lh";
      l = "ls -lAh";
      lg = "lazygit";
      "..." = "cd ../..";
      "...." = "cd ../../..";
      "rgg" = "rg -t go";
    };
    plugins = [
      {
        name = "fzf-tab";
        src = pkgs.zsh-fzf-tab + "/share/fzf-tab";
      }
      {
        name = "fzf-tab-source";
        src = pkgs.fetchFromGitHub {
          owner = "Freed-Wu";
          repo = "fzf-tab-source";
          rev = "5463698036f5e23ef275b4b55c42551879ebfab4";
          hash = "sha256-ar025RTlDFWEnE9Ql8WBz4tiBmz1B2tsZiRI2/mVCDI=";
        };
      }
      {
        name = "zsh-nix-shell";
        src = pkgs.zsh-nix-shell + "/share/zsh-nix-shell";
      }
    ];
  };
  programs.bash.enable = false;

  # This value determines the home Manager release that your
  # configuration is compatible with. This helps avoid breakage
  # when a new home Manager release introduces backwards
  # incompatible changes.
  #
  # You can update home Manager without changing this value. See
  # the home Manager release notes for a list of state version
  # changes in each release.
  home.stateVersion = "24.11";

  # Let home Manager install and manage itself.
  programs.home-manager.enable = true;

  programs.go = {
    enable = true;
    env.GOBIN = "${config.home.homeDirectory}/.local/bin";
    package = unstable-pkgs.go_1_27;
  };

  programs.helix = {
    enable = true;
    package = unstable-pkgs.helix;
    settings = {
      theme = "catppuccin_frappe";
      editor = {
        cursor-shape = {
          normal = "block";
          insert = "bar";
          select = "underline";
        };
        file-picker.hidden = false;
        soft-wrap.enable = true;
        bufferline = "always";
      };
      keys.normal = {
        "A-}" = "goto_next_buffer";
        "A-{" = "goto_previous_buffer";
        space.m = ":sh pandoc %{buffer_name} -s --katex -o /tmp/preview.html && xdg-open /tmp/preview.html";
      };
    };
    languages.language = [
      {
        name = "nix";
        auto-format = true;
        formatter.command = "alejandra";
      }
      {
        name = "zig";
        auto-format = true;
      }
      {
        name = "go";
        auto-format = true;
        formatter = ["gofmt"];
        language-servers = ["gopls"];
      }
      {
        name = "janet";
        auto-format = true;
        formatter.command = "janet-format";
        language-servers = ["janet-lsp"];
      }
      {
        name = "python";
        auto-format = true;
        formatter = {
          command = "ruff";
          args = ["format" "-"];
        };
        language-servers = ["basedpyright" "ruff"];
      }
    ];
    languages.language-server.basedpyright = {
      command = "basedpyright-langserver";
      args = ["--stdio"];
      # Default mode ("recommended") is noisy on untyped code.
      config.basedpyright.analysis.typeCheckingMode = "standard";
    };
    languages.language-server.ruff = {
      command = "ruff";
      args = ["server"];
    };
    languages.language-server.janet-lsp = {
      command = "janet-lsp";
    };
    languages.language-server.gopls = {
      command = "gopls";
      config = {
        analyses = {
          unusedparams = true;
          nilness = true;
        };
        staticcheck = true;
        gofumpt = true;
        env = {GOFLAGS = "-tags=tests,integration,e2e";};
      };
    };
  };

  programs.tmux = {
    enable = true;
    terminal = "tmux-256color";
    keyMode = "vi";
    extraConfig = ''
      # vi copy mode improvements
      bind -T copy-mode-vi v send -X begin-selection
      bind -T copy-mode-vi y send -X copy-selection-and-cancel
      bind -T copy-mode-vi r send -X rectangle-toggle

      # Use v to trigger selection
      # Use y to yank current selection
      # Search with / just like in vim

      # Add visual indication of copy mode and selection
      set-window-option -g mode-style bg=colour4,fg=colour0

      set -sg escape-time 10

      # New windows will inherit current path
      bind c new-window -c "#{pane_current_path}"

      # Styling
      set -g clock-mode-style 24
      set -g copy-mode-current-match-style bg=#89ca78,fg=#282C34
      set -g copy-mode-mark-style bg=#ffffff,fg=#282C34
      set -g copy-mode-match-style bg=#ffffff,fg=#282C34
      set -g cursor-style blinking-block
      set -g message-command-style bg=#22252C,fg=#abb2bf
      set -g message-style bg=#22252C,fg=#abb2bf
      set -g mode-style bg=#89ca78,fg=#282C34
      set -g pane-active-border-style bg=#282C34,fg=#89ca78,bold
      set -g pane-border-format "#{pane_index} #{pane_current_command} (#{pane_pid})"
      set -g pane-border-indicators colour
      set -g pane-border-lines heavy
      set -g pane-border-status top
      set -g pane-border-style bg="#282C34"
      set -g status-justify left
      set -g status-left-length 20
      set -g status-left "#{?session_grouped,#[bg=#61afef fg=#000000] #{session_group} #[bg=#d55fde fg=#61afef],}#[bg=#d55fde fg=#000000] #S#[noitalics] #[bg=#22252C fg=#d55fde]"
      set -g status-position bottom
      set -g status-right "#[bg=#22252C fg=#be5046]#[bg=#be5046 fg=#000000] #H #[bg=#be5046 fg=#d19a66]#[bg=#d19a66 fg=#000000] #(date +%Y-%m-%d) #[bg=#d19a66 fg=#e5c07b]#[bg=#e5c07b fg=#000000] #(date +%H:%M) "
      set -g status-style bg=#22252C,fg=#000000
      set -g window-status-activity-style noreverse,bold
      set -g window-status-bell-style noreverse,bold
      set -g window-status-current-format " #I:#W#F "
      set -g window-status-current-style fg=#89ca78,bold
      set -g window-status-format " #I:#W#F "
      set -g window-status-style fg=#abb2bf
      set -g window-status-last-style fg=#2bbac5,bold
      set -g window-status-separator "#[bg=#22252C fg=#abb2bf]"
      set -g window-style bg=#282C34


      # split panes using | and -
      bind | split-window -h
      bind - split-window -v
      unbind '"'
      unbind %

      # enable mouse control (clickable windows, panes, resizable panes)
      set -g mouse on

      # toggle status line visibility
      bind b set -g status
    '';
  };

  programs.navi = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      cheats = {
        paths = ["${config.home.homeDirectory}/.local/share/navi/cheats"];
      };
      finder = {
        command = "fzf";
      };
      shell = {
        command = "zsh";
      };
    };
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
    config.load_env = true;
  };

  home.file.".local/bin/terraform".source = "${unstable-pkgs.opentofu}/bin/tofu";
  home.file.".local/share/navi/cheats" = {
    source = ./navi/cheats;
    recursive = true;
  };

  home.file.".config/lazygit/config.yml" = {
    source = ./lazygit/config/config.yml;
  };
  home.file.".config/ghostty/config" = {
    source = ./ghostty/config;
  };
  home.file.".config/ghostty/tabs.css" = {
    source = ./ghostty/tabs.css;
  };

  # Niri session (selectable in GDM on zenbook; see programs.niri there).
  home.file.".config/niri/config.kdl" = lib.mkIf (!isHeadless) {
    source = ./niri/config.kdl;
  };
  home.file.".config/waybar/config.jsonc" = lib.mkIf (!isHeadless) {
    source = ./niri/waybar.jsonc;
  };
  home.file.".config/mako/config" = lib.mkIf (!isHeadless) {
    source = ./niri/mako.conf;
  };

  home.sessionVariables = {
    RUSTUP_HOME = "${config.home.homeDirectory}/.rustup";
    CARGO_HOME = "${config.home.homeDirectory}/.cargo";
    DOCKER_HOST = "unix://\${XDG_RUNTIME_DIR}/podman/podman.sock";
    NIX_LD = "$(cat ${pkgs.stdenv.cc}/nix-support/dynamic-linker)";
  };

  home.sessionPath = ["$HOME/.cargo/bin"];
  dconf.settings = lib.mkIf (!isHeadless) {
    "org/gnome/shell" = {
      disable-user-extensions = false;
      # NOTE: this list is authoritative. Any extension you enabled by hand
      # must be added here or GNOME will disable it on the next rebuild.
      # Check current ones with: dconf read /org/gnome/shell/enabled-extensions
      enabled-extensions = [
        pkgs.gnomeExtensions.paperwm.extensionUuid
      ];
    };

    # PaperWM navigation mirrors Helix/tmux muscle memory: Super+hjkl moves
    # focus across the scroll, Super+Shift+hjkl moves the focused window.
    # Arrow keys still work as PaperWM's documented defaults.
    "org/gnome/shell/extensions/paperwm/keybindings" = {
      # Cycling focus: bind the -loop variants (wrap at the ends of the strip /
      # column) and clear the plain switch-* (which stop dead at the edge).
      # h/l wrap around the column strip; j/k wrap within the current column.
      switch-left = [];
      switch-right = [];
      switch-up = [];
      switch-down = [];
      switch-left-loop = ["<Super>Left" "<Super>h"];
      switch-right-loop = ["<Super>Right" "<Super>l"];
      switch-up-loop = ["<Super>Up" "<Super>k"];
      switch-down-loop = ["<Super>Down" "<Super>j"];
      move-left = ["<Super><Ctrl>Left" "<Super><Shift>h"];
      move-down = ["<Super><Ctrl>Down" "<Super><Shift>j"];
      move-up = ["<Super><Ctrl>Up" "<Super><Shift>k"];
      move-right = ["<Super><Ctrl>Right" "<Super><Shift>l"];
      # Cross-display actions on hjkl letters (PaperWM's arrow defaults collide
      # with GNOME's move-to-monitor / switch-to-workspace; letters dodge it).
      # h/l = left/right neighbour, j/k = below/above neighbour — bind all four
      # directions so it works whatever the layout. NB: this setup stacks the
      # two displays vertically, so j/k is the live pair (h/l no-op: no L/R
      # neighbour). Ctrl = focus display, +Shift = move window to display;
      # Alt = swap workspaces, +Shift = move workspace to display.
      switch-monitor-left = ["<Super><Ctrl>h"];
      switch-monitor-right = ["<Super><Ctrl>l"];
      switch-monitor-below = ["<Super><Ctrl>j"];
      switch-monitor-above = ["<Super><Ctrl>k"];
      move-monitor-left = ["<Super><Ctrl><Shift>h"];
      move-monitor-right = ["<Super><Ctrl><Shift>l"];
      move-monitor-below = ["<Super><Ctrl><Shift>j"];
      move-monitor-above = ["<Super><Ctrl><Shift>k"];
      swap-monitor-left = ["<Super><Alt>h"];
      swap-monitor-right = ["<Super><Alt>l"];
      swap-monitor-below = ["<Super><Alt>j"];
      swap-monitor-above = ["<Super><Alt>k"];
      move-space-monitor-left = ["<Super><Alt><Shift>h"];
      move-space-monitor-right = ["<Super><Alt><Shift>l"];
      move-space-monitor-below = ["<Super><Alt><Shift>j"];
      move-space-monitor-above = ["<Super><Alt><Shift>k"];
      # Unbind switch-first (was Super+Home, "focus first column"). It collided
      # with GNOME's switch-to-workspace-1 default (also Super+Home), and
      # PaperWM's conflict resolver kept wiping our Super+1 workspace jump to
      # empty. Freeing Super+Home removes the conflict so Super+1 sticks.
      switch-first = [];
    };

    # Gaps/margins (PaperWM defaults to 20px). Minimal-seam setup: a 2px gap
    # just to read the boundary between same-themed windows, zero edge margins
    # to reclaim all screen real estate.
    "org/gnome/shell/extensions/paperwm" = {
      show-focus-mode-icon = false;
      window-gap = 2;
      # Where new windows land relative to the focused one: RIGHT 0, LEFT 1,
      # START 2, END 3. Pinned because PaperWM lets this be flipped at runtime
      # (Super+Shift+w cycles it, as does the topbar position icon) and the
      # change persists in dconf.
      open-window-position = 0;
      horizontal-margin = 0;
      vertical-margin = 0;
      vertical-margin-bottom = 0;
    };

    # Fixed pool of 4 workspaces instead of GNOME's dynamic auto-managed set,
    # for stable indices. num-workspaces only applies when dynamic is off.
    # PaperWM presents each as an independent scrollable space.
    "org/gnome/mutter" = {
      dynamic-workspaces = false;
    };
    "org/gnome/desktop/wm/preferences" = {
      num-workspaces = 4;
    };

    # Free Super+h / Super+l for PaperWM: GNOME binds them to minimize and
    # lock-screen by default. Lock moves to Super+Ctrl+Delete (preserved; note
    # Super+Ctrl+l is now switch-monitor-right); minimize is dropped since a
    # tiling layout doesn't really use it.
    "org/gnome/desktop/wm/keybindings" = {
      minimize = [];
      # Direct workspace jumps. PaperWM cooperates: it hooks Mutter's generic
      # switch-workspace signal, so native switch-to-workspace-N drives its
      # spaces (incl. non-adjacent jumps). Frees the same keys from GNOME's
      # dash app-launch in the shell block below.
      switch-to-workspace-1 = ["<Super>1"];
      switch-to-workspace-2 = ["<Super>2"];
      switch-to-workspace-3 = ["<Super>3"];
      switch-to-workspace-4 = ["<Super>4"];
      # Send focused window to workspace N (and follow it there). PaperWM
      # re-tiles it: the destination workspace's window-added handler runs
      # insertWindow. Super+Shift+digits are free in GNOME.
      move-to-workspace-1 = ["<Super><Shift>1"];
      move-to-workspace-2 = ["<Super><Shift>2"];
      move-to-workspace-3 = ["<Super><Shift>3"];
      move-to-workspace-4 = ["<Super><Shift>4"];
    };
    # Free Super+1..4 from GNOME's "launch favourite app N" (dash); Super+5..9
    # still launch dash favourites.
    "org/gnome/shell/keybindings" = {
      switch-to-application-1 = [];
      switch-to-application-2 = [];
      switch-to-application-3 = [];
      switch-to-application-4 = [];
    };
    "org/gnome/settings-daemon/plugins/media-keys" = {
      screensaver = ["<Super><Ctrl>Delete"];
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ghostty/"
      ];
    };
    # Super+G launches Ghostty from anywhere (PaperWM's Super+Return only opens
    # a new window of the *focused* app). Mnemonic: G for ghostty.
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/ghostty" = {
      name = "Launch Ghostty";
      command = "ghostty";
      binding = "<Super>g";
    };
  };
  # Enable clipman service
  systemd.user.services.clipman = lib.mkIf (!isHeadless) {
    Unit = {
      Description = "Clipboard manager";
      After = ["graphical-session-pre.target"];
      PartOf = ["graphical-session.target"];
    };
    Install.WantedBy = ["graphical-session.target"];
    Service = {
      ExecStart = "${pkgs.wl-clipboard}/bin/wl-paste -t text --watch ${pkgs.clipman}/bin/clipman store";
      Restart = "always";
    };
  };
  home.file.".config/containers/containers.conf".text = ''
    [network]
    default_network = "podman"
  '';
  home.activation.podmanIPv6Network = lib.hm.dag.entryAfter ["writeBoundary"] ''
    if ! ${pkgs.podman}/bin/podman network exists podman 2>/dev/null; then
      ${pkgs.podman}/bin/podman network create --ipv6 podman || true
    fi
  '';
}
