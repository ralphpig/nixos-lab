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

  # If I need docker
  # virtualisation.podman.enable = true;
  # virtualisation.podman.dockerSocket.enable = true;
  # virtualisation.oci-containers.backend = "podman";
  virtualisation.docker = {
    enable = true;
  };
}
