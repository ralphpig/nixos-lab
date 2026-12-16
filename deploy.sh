#!/usr/bin/env bash
set -e

if [[ -z "${NIXOS_HOST:-}" ]]; then
  echo "NIXOS_HOST environment variable must be set (user@host.domain.com)" >&2
  exit 1
fi

# Secrets are NOT synced: secrets.yaml is sops-encrypted and committed, and is
# decrypted on the host with its SSH host key. env.nix holds non-secret config only.
#
# /etc/nixos on the host is what system.autoUpgrade builds from (path:/etc/nixos).
rsync -rv \
  --delete \
  --chmod=D700,F600 \
  --exclude='/.git/' \
  --exclude='/secrets/' \
  --rsync-path="sudo rsync" \
  ./ ${NIXOS_HOST}:/etc/nixos/

# `path:` (not a git flake) so the gitignored env.nix is included.
# --build-host ${NIXOS_HOST} \
nixos-rebuild \
  --target-host ${NIXOS_HOST} \
  --flake "path:$(pwd)#nixos-lab" \
  switch
