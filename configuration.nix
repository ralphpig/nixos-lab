{
  pkgs,
  ...
}:

let
  cfg = import ./env.nix;
in
{
  _module.args.cfg = cfg;

  imports = [
    ./hardware-configuration.nix
    ./services.nix
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  # Allow serial login
  boot.kernelParams = [
    "nomodeset" # No GPU. Avoid DRM/TTM kernel failure
    "console=tty0"
    "console=ttyS0,115200n8"
  ];
  services.getty.extraArgs = [
    "--keep-baud"
    "115200"
    "ttyS0"
  ];

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  # Flakes only; nixpkgs comes from flake.lock (NIX_PATH/registry are set from it).
  nix.channel.enable = false;

  system.autoUpgrade = {
    enable = true;
    # /etc/nixos is rsynced by deploy.sh (no .git, includes env.nix) => path: flake.
    flake = "path:/etc/nixos#nixos-lab";
    # Pull the latest nixos-26.11 (etc.) each night without rewriting the lock
    # deployed from the repo. The repo's flake.lock stays the source of truth.
    upgrade = false;
    flags = [
      "--recreate-lock-file"
      "--no-write-lock-file"
    ];
    allowReboot = true;
    dates = "03:00";
    rebootWindow = {
      lower = "03:00";
      upper = "05:00";
    };
  };

  services.openssh = {
    enable = true;
    settings.PermitRootLogin = "prohibit-password";
  };
  networking = {
    hostName = "nixos-lab";
    networkmanager.enable = true;
  };

  time.timeZone = "America/New_York";
  users = {
    users.root = {
      openssh.authorizedKeys.keys = cfg.root_user.ssh_public_keys;
    };

    users."${cfg.user.name}" = {
      isNormalUser = true;
      openssh.authorizedKeys.keys = cfg.user.ssh_public_keys;
      extraGroups = [
        "wheel"
        "docker"
        "factorio"
        "minecraft"
      ];
    };
  };

  programs.neovim = {
    enable = true;
    vimAlias = true;
    viAlias = true;
    defaultEditor = true;
    configure = {
      customRC = ''
        set shiftwidth=2 smarttab
        set expandtab
        set tabstop=8 softtabstop=0
      '';
    };
  };

  nixpkgs.config.allowUnfree = true;
  environment.systemPackages = with pkgs; [
    git
    wget
    ripgrep
  ];

  # Don't change ever
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Don't change ever
}
