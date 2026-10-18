{ username, hostname, config, pkgs, inputs, ... }:

let
  inherit (pkgs) lib;
in {

  nixpkgs = {
    config = {
      allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [
        "dropbox"
        "firefox-bin"
        "firefox-bin-unwrapped"
        "google-chrome"
        "nosql-workbench"
        "obsidian"
        "spotify"
        "vscode"
      ];
    };
  };

  # needed for nixd to be able to find correct packages
  nix = let
    flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  in {
    # see https://github.com/Misterio77/nix-config/blob/36f76f9a4e6dd45c692755858a248c26883184f5/hosts/common/global/nix.nix#L39
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
    registry = lib.mapAttrs (_: flake: {inherit flake;}) flakeInputs;

    package = pkgs.nix; # required for generating nix.conf
    settings.experimental-features = [
      "flakes"
      "nix-command"
      "pipe-operators"
    ];

    gc = {
      automatic = true;
      dates = "weekly";
      options   = "--delete-older-than 30d";
    };
  };

  home = {
    username = username;
    homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin
    then "/Users/${username}"
    else "/home/${username}";
    stateVersion = "25.11";
    keyboard = {
      layout = "us,th";
      variant = "altgr-intl,";
      options = "grp:win_space_toggle";
    };
    packages = import ./packages.nix { inherit pkgs; };
    sessionPath = [
      (toString ./bin)
      "$HOME/.cargo/bin"
    ];
    file = {
      "${config.xdg.configHome}/herdr/config.toml".source =
        config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/home-manager/config/herdr-config.toml";
      "${config.home.homeDirectory}/.agents/skills/herdr".source =
        "${pkgs.herdr}/share/skills/herdr/herdr";
      "${config.home.homeDirectory}/.agents/skills/hunk-review".source =
        "${pkgs.hunk}/share/skills/hunk/hunk-review";
    } // (let
      clangdConfig = config.lib.file.mkOutOfStoreSymlink "${config.xdg.configHome}/home-manager/config/clangd.yaml";
    in if pkgs.stdenv.hostPlatform.isDarwin then {
      "${config.home.homeDirectory}/Library/Preferences/clangd/config.yaml".source = clangdConfig;
    }
    else {
      "${config.xdg.configHome}/clangd/config.yaml".source = clangdConfig;
    });
  };

  programs = import ./programs.nix {
    inherit hostname config pkgs;
  };

  fonts.fontconfig = {
    enable = true;
  };

  services = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    gpg-agent = {
      enable = true;
      pinentry.package = pkgs.pinentry-all;
    };

    lorri = {
      enable = true;
    };
  };
}
