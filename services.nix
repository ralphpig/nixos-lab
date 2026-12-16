{
  ...
}:

{
  imports = [
    ./secrets.nix
    ./services/dyndns.nix
    ./services/factorio.nix
    ./services/home_assistant.nix
    ./services/minecraft.nix
    ./services/n8n.nix
    ./services/pihole.nix
    ./services/traefik.nix
  ];

  boot.supportedFilesystems = [ "nfs" ];
  services.rpcbind.enable = true;

  # Docker: ad-hoc `docker compose` stacks.
  virtualisation.docker = {
    enable = true;
  };

  # Podman: declarative containers (virtualisation.oci-containers).
  # dockerCompat / dockerSocket must stay off; they conflict with docker.
  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";
}
