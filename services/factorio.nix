{
  config,
  lib,
  pkgs,
  cfg,
  ...
}:

let
  dataDir = "/var/lib/factorio"; # NFS mount, bind-mounted to /factorio in the container
  # Fully qualified: `podman auto-update` requires it.
  image = "docker.io/factoriotools/factorio:stable-rootless";
  port = 34197;

  uid = config.users.users.factorio.uid;
  gid = config.users.groups.factorio.gid;

  # Explicit mod list, written to mods/mod-list.json on every start (Factorio's own
  # edits are overwritten). Non-DLC mods also need their .zip in mods/.
  # space-age requires elevated-rails and quality.
  mods = {
    base = true;
    elevated-rails = false;
    quality = false;
    space-age = false;
  };

  modList = pkgs.writeText "factorio-mod-list.json" (
    builtins.toJSON {
      mods = lib.mapAttrsToList (name: enabled: { inherit name enabled; }) mods;
    }
  );

  # The image's docker-dlc.sh always runs and enables/disables these DLC entries in
  # mod-list.json from DLC_SPACE_AGE. Passing exactly the DLC mods enabled above (a
  # space-separated list) makes it agree with modList, so it changes nothing.
  # ("recycler" is in the image's list; it just gets an `enabled: false` entry.)
  dlcMods = [
    "elevated-rails"
    "quality"
    "space-age"
    "recycler"
  ];
  enabledDlc = lib.filter (m: mods.${m} or false) dlcMods;

  # save_name = "space-age-2026";
  save_name = "hotel-ralphpig-2026";

  # Declarative overrides, deep-merged into config/server-settings.json on every start.
  # Anything not set here (passwords, tokens, autosave, ...) stays as written in that file.
  serverSettings = pkgs.writeText "factorio-server-settings.json" (
    builtins.toJSON {
      name = "Piggy Wiggy";
      description = "wig that pig";
      visibility = {
        public = false;
        lan = true;
      };
    }
  );

  adminList = pkgs.writeText "factorio-server-adminlist.json" (builtins.toJSON [ "ralphpig" ]);
in
{
  users = {
    users.factorio = {
      isSystemUser = true;
      uid = 2002; # svc_factorio
      group = "factorio";
    };

    groups.factorio = {
      gid = 2002; # svc_factorio
    };
  };

  fileSystems."${dataDir}" = {
    device = "${cfg.nas.ip}:/mnt/core/game/factorio";
    fsType = "nfs";
    options = [
      "nfsvers=3"
      "nolock"
      "soft"
      "rw"
    ];
  };

  # The rootless image never chowns /factorio (the regular image does `chown -R` as
  # root on every start, which is slow on NFS and fails under root_squash). We run it
  # as the host's factorio UID/GID, so files on the NAS stay owned by 2002:2002.
  virtualisation.oci-containers.containers.factorio = {
    inherit image;
    user = "${toString uid}:${toString gid}";
    volumes = [ "${dataDir}:/factorio" ];
    # Host networking: no NAT, so docker's FORWARD-DROP rules can't interfere with
    # podman, and the NixOS firewall below governs access. RCON (27015/tcp) listens
    # on the host but is not opened in the firewall.
    networks = [ "host" ];
    labels = {
      # Picked up by podman-auto-update.timer (see below).
      "io.containers.autoupdate" = "registry";
    };
    environment = {
      SAVE_NAME = save_name; # saves/<save_name>.zip
      LOAD_LATEST_SAVE = "false";
      # Derived from `mods` above; see dlcMods. "" means all DLC mods disabled.
      DLC_SPACE_AGE = lib.concatStringsSep " " enabledDlc;
    };
    extraOptions = [
      # Factorio saves the map on SIGTERM; the default 10s before SIGKILL can cut a
      # save short. (systemd's TimeoutStopSec for the unit is 120s.)
      "--stop-timeout=110"
    ];
  };

  systemd.services.podman-factorio.unitConfig.RequiresMountsFor = [ dataDir ];

  # Runs as the factorio user (not root) so it works with NFS root_squash.
  systemd.services.factorio-config = {
    description = "Apply declarative Factorio server settings";
    requiredBy = [ "podman-factorio.service" ];
    before = [ "podman-factorio.service" ];
    unitConfig.RequiresMountsFor = [ dataDir ];
    path = [
      pkgs.jq
      pkgs.coreutils
    ];
    serviceConfig = {
      Type = "oneshot";
      User = "factorio";
      Group = "factorio";
      UMask = "0027";
      WorkingDirectory = dataDir;
    };
    script = ''
      mkdir -p config saves mods
      f=config/server-settings.json
      [ -e "$f" ] || echo '{}' > "$f"
      jq -s '.[0] * .[1]' "$f" ${serverSettings} > "$f.tmp"
      mv "$f.tmp" "$f"
      cat ${adminList} > config/server-adminlist.json
      cat ${modList} > mods/mod-list.json
    '';
  };

  # Daily 05:00: podman pulls every container labelled io.containers.autoupdate=registry,
  # restarts it only if the image changed, and rolls back if the new one fails to start.
  # The unit ships with podman (daily + 15 min jitter); this drop-in pins it to 05:00.
  systemd.timers.podman-auto-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = [
        "" # clear the packaged `daily`
        "*-*-* 05:00:00"
      ];
      RandomizedDelaySec = 0;
      Persistent = true;
    };
  };

  networking.firewall.allowedUDPPorts = [ port ];
}
