{
  theme,
  config,
  pkgs,
  lib,
  userConfig,
  ...
}: let
  nix-search = pkgs.nix-search-tv;
in {
  home.packages = with pkgs; [
    nix-search
    ansifilter
    nh
    speedtest-go
    eza
    calcurse
    delta
    lazygit
  ];
  programs.gh = {
    enable = true;
    settings = {
      git_protocol = "https";
    };
  };
  # gh reads auth from ~/.config/gh/hosts.yml, which `gh auth login`
  # cannot create here because the agenix token lacks the required
  # read:org scope. Write it directly from the secret at activation
  # time so gh works in interactive and non-interactive shells.
  # Next token rotation should add read:org and gist scopes.
  home.activation.ghAuth = lib.hm.dag.entryAfter ["writeBoundary"] ''
    token_file="/run/agenix/github-token"
    if [[ -f "$token_file" ]]; then
      token="$(cat "$token_file")"
      if [[ -n "$token" ]]; then
        mkdir -p "$HOME/.config/gh"
        umask 077
        printf 'github.com:\n    user: BojanKonjevic\n    oauth_token: %s\n    git_protocol: https\n' "$token" > "$HOME/.config/gh/hosts.yml"
        chmod 600 "$HOME/.config/gh/hosts.yml"
      fi
    fi
  '';
  programs.zoxide.enable = true;
  programs.broot.enable = true;
  programs.bat.enable = true;
  programs.btop.enable = true;
  programs.cava.enable = true;
  programs.git = {
    enable = true;
    settings = {
      user.name = userConfig.fullName;
      user.email = userConfig.email;
      init.defaultBranch = "main";
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = {
        navigate = true;
        dark = true;
        side-by-side = true;
        line-numbers = true;
        syntax-theme = "Catppuccin Mocha";
      };
      merge.conflictstyle = "diff3";
      diff.colorMoved = "default";
    };
  };
  programs.ghostty = {
    enable = true;
    package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin null;
    settings =
      {
        font-family = theme.fontName;
        font-family-bold = theme.fontName;
        font-family-italic = theme.fontName;
        font-family-bold-italic = theme.fontName;

        cursor-style = "block";
        cursor-style-blink = false;

        window-decoration = false;

        window-padding-x = "10,10";
        window-padding-y = "0,10";

        font-style = "Bold";
        font-style-bold = "Bold";
        font-style-italic = "Bold Italic";
        font-style-bold-italic = "Bold Italic";

        copy-on-select = false;
        clipboard-read = "allow";
        clipboard-write = "allow";
        clipboard-paste-protection = false;

        shell-integration = "zsh";

        confirm-close-surface = false;

        keybind = [
          "super+ctrl+alt+q=quit"
          "super+shift+j=unbind"
          "super+ctrl+shift+j=unbind"
          "super+q=unbind"
          "super+f=unbind"
          "super+a=unbind"
          "super+1=unbind"
          "super+2=unbind"
          "super+3=unbind"
          "super+4=unbind"
          "super+digit_1=unbind"
          "super+digit_2=unbind"
          "super+digit_3=unbind"
          "super+digit_4=unbind"
        ];

        theme = "catppuccin-mocha";

        background-opacity = 0.90;
        background-opacity-cells = true;
        background-blur = true;
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        maximize = true;
      };
  };
  programs.zsh = {
    enable = true;
    dotDir = "${config.xdg.configHome}/zsh";
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;
    plugins = [
      {
        name = "zsh-vi-mode";
        src = pkgs.zsh-vi-mode;
        file = "share/zsh-vi-mode/zsh-vi-mode.plugin.zsh";
      }
    ];
    shellAliases = let
      nhSwitch =
        if pkgs.stdenv.hostPlatform.isDarwin
        then "nh darwin switch"
        else "nh os switch";
    in {
      zl = "zellij";
      v = "nvim";
      lg = "lazygit";
      oc = "opencode";
      vf = "nvim +'lua vim.defer_fn(function() require(\"telescope.builtin\").find_files() end, 0)'";
      dev = "nix develop";
      cal = "calcurse";
      hf = "cd ${userConfig.dotfilesDir} && nvim +'lua vim.defer_fn(function() require(\"telescope.builtin\").find_files() end, 0)'";
      leet = "nvim -c 'Leet'";
      n = "nvim ${userConfig.notesFile}";
      ns = "nix-search-tv print | fzf --preview 'nix-search-tv preview {}' --scheme history";
      ls = "eza --icons -l";
      net = "speedtest-go --server=14476";
      cat = "bat";
      l = "eza -alh --icons --group-directories-first";
      br = "br --hidden";
      brd = "br --sizes --sort-by-size";
      yt = "yttranscript";
      gi = "ingest";
      nr = nhSwitch;
      ngc = "nh clean all --keep 10";
      gp = "git push";
      gl = "git log";
    };
    initContent = ''
      export HOMEBREW_NO_AUTO_UPDATE=1
      export HOMEBREW_NO_ENV_HINTS=1
      export HOMEBREW_NO_VERIFY_ATTESTATIONS=1
      export PATH="${userConfig.homeDirectory}/.local/bin:$PATH"
      # Lazy-loaded on first prompt so child processes of non-interactive shells
      # don't inherit tokens they never use.
      __lazy_agenix() {
        [[ -n "''${GITHUB_TOKEN-}" ]] || export GITHUB_TOKEN="$(</run/agenix/github-token 2>/dev/null || true)"
        [[ -n "''${CACHIX_AUTH_TOKEN-}" ]] || export CACHIX_AUTH_TOKEN="$(</run/agenix/cachix-token 2>/dev/null || true)"
        [[ -n "''${UV_PUBLISH_TOKEN-}" ]] || export UV_PUBLISH_TOKEN="$(</run/agenix/pypi-key 2>/dev/null || true)"
        precmd_functions=(''${precmd_functions:#__lazy_agenix})
      }
      precmd_functions+=(__lazy_agenix)

      nu() {
        ${
        if pkgs.stdenv.hostPlatform.isDarwin
        then "nh darwin switch -u"
        else "nh os switch -u"
      } \
          && cachix push bojan-dotfiles /run/current-system \
          ${
        if pkgs.stdenv.hostPlatform.isDarwin
        then ''
          && echo "Updating Homebrew..." \
          && brew update \
          && brew upgrade \
          && brew cleanup
        ''
        else ""
      }
      }

      gc() {
        git commit -m "$*"
      }

      zstyle ':completion:*' menu select
      zstyle ':completion:*' matcher-list \
          'm:{a-zA-Z}={A-Za-z}' \
          'r:|[._-]=* r:|=*'

      setopt HIST_IGNORE_SPACE
      setopt AUTO_CD
      setopt AUTO_PUSHD
      setopt PUSHD_IGNORE_DUPS
      setopt PUSHD_SILENT

      export NH_OS_FLAKE="${userConfig.dotfilesDir}"
      export NH_DARWIN_FLAKE="${userConfig.dotfilesDir}"
      export STARSHIP_VI_MODE=1
      ZVM_VI_INSERT_TAB_KEY=

      zvm_after_init() {
        eval "$(fzf --zsh)"
        if [[ -z "$_direnv_hooked" ]]; then
          eval "$(direnv hook zsh)"
          export _direnv_hooked=1
        fi
        bindkey -M viins '^I' menu-complete
        bindkey -M viins '^[[Z' autosuggest-accept
      }
    '';
  };
  programs.fzf = {
    enable = true;
    enableZshIntegration = false;
    defaultOptions = [
      "--height=40%"
      "--layout=reverse"
      "--border=rounded"
      "--preview-window=right:55%:wrap"
    ];
  };
  programs.atuin = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      style = "compact";
      search_mode = "fuzzy";
      filter_mode_shell_up_arrow = "session";
      show_preview = true;
      exit_mode = "return-query";
      secrets_filter = true;
    };
  };
  programs.starship = {
    enable = true;
    # cctools ld crashes (SIGTRAP) on Tahoe; use LLVM's ld64.lld instead
    package = pkgs.starship.overrideAttrs (old: {
      RUSTFLAGS = (old.RUSTFLAGS or "") + " -C link-arg=-fuse-ld=${pkgs.llvmPackages.bintools-unwrapped}/bin/ld64.lld";
    });
    settings = {
      add_newline = true;
      format = ''
        $directory$nix_shell$python$git_branch$git_status$cmd_duration
        $character
      '';
      directory = {
        truncation_length = 3;
      };
      nix_shell = {
        symbol = "❄️ ";
        format = "[$symbol$name]($style) ";
      };
      python = {
        symbol = "🐍";
        format = "[$symbol $version]($style) ";
      };
      package = {
        format = "📦 $version ";
        disabled = false;
      };
      git_branch = {
        symbol = " ";
      };
      git_status = {
        format = "([\\[$all_status$ahead_behind\\]]($style)) ";
      };
      cmd_duration = {
        min_time = 1000;
        format = "󰔚 [$duration]($style) ";
      };
      character = {
        success_symbol = "[❯](green)";
        error_symbol = "[❯](red)";
        vimcmd_symbol = "[❮](blue)";
      };
    };
  };
  programs.direnv = {
    enable = true;
    enableZshIntegration = false;
    nix-direnv.enable = true;
    config = {
      hide_env_diff = true;
    };
  };
  home.file.".hushlogin".text = "";
  xdg.configFile."opencode/opencode.jsonc" = {
    force = true;
    text = builtins.toJSON {
      "$schema" = "https://opencode.ai/config.json";
      instructions = [
        "${userConfig.homeDirectory}/Documents/Obsidian/agents/AGENTS.md"
      ];
      skills = {
        paths = [
          "${userConfig.homeDirectory}/Documents/Obsidian/agents/skills"
        ];
      };
      permission = {
        external_directory = {
          "${userConfig.homeDirectory}/.config/**" = "allow";
          "${userConfig.homeDirectory}/dotfiles/**" = "allow";
          "${userConfig.homeDirectory}/Projects/**" = "allow";
          "${userConfig.homeDirectory}/Downloads/**" = "allow";
          "${userConfig.homeDirectory}/Documents/Obsidian/**" = "allow";
          "${userConfig.homeDirectory}/.pp/**" = "allow";
          "/tmp/**" = "allow";
          "/var/**" = "allow";
        };
        read = {
          "${userConfig.homeDirectory}/.config/**" = "allow";
          "${userConfig.homeDirectory}/dotfiles/**" = "allow";
          "${userConfig.homeDirectory}/Projects/**" = "allow";
          "${userConfig.homeDirectory}/Downloads/**" = "allow";
          "${userConfig.homeDirectory}/Documents/Obsidian/**" = "allow";
          "${userConfig.homeDirectory}/.pp/**" = "allow";
          "/tmp/**" = "allow";
          "/var/**" = "allow";
        };
        edit = {
          "${userConfig.homeDirectory}/dotfiles/**" = "allow";
          "${userConfig.homeDirectory}/Projects/**" = "allow";
          "${userConfig.homeDirectory}/Downloads/**" = "allow";
          "${userConfig.homeDirectory}/Documents/Obsidian/**" = "allow";
          "${userConfig.homeDirectory}/.pp/**" = "allow";
          "/tmp/**" = "allow";
          "/var/**" = "allow";
        };
      };
    };
  };
}
