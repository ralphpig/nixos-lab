{
  description = "nixos-lab";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # NOTE: env.nix is gitignored, so this flake must be referenced as a `path:`
  # flake (e.g. `path:.#nixos-lab`), not a git flake, or env.nix is invisible.
  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      sops-nix,
      ...
    }:
    {
      nixosConfigurations.nixos-lab = nixpkgs.lib.nixosSystem {
        modules = [
          sops-nix.nixosModules.sops
          ./configuration.nix
          {
            # Exposes `pkgs.unstable.<pkg>` (replaces `import <nixpkgs-unstable>`).
            nixpkgs.overlays = [
              (final: _prev: {
                unstable = import nixpkgs-unstable {
                  inherit (final.stdenv.hostPlatform) system;
                  inherit (final) config;
                };
              })
            ];
          }
        ];
      };
    };
}
