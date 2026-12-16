# The sops-nix module itself is imported in flake.nix (pinned via flake.lock).
{
  ...
}:

{
  sops = {
    # Encrypted file, safe to commit. Edit with: sops secrets.yaml
    defaultSopsFile = ./secrets.yaml;
    # Decryption key is derived from the host's SSH ed25519 key (see .sops.yaml).
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    age.generateKey = false;

    # Decrypted at activation to /run/secrets (tmpfs, root-only), never in the Nix store.
    secrets.cloudflare_api_token = { };
  };
}
