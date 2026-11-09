{
  cfg,
  config,
  ...
}:
{
  systemd.services.ddclient = {
    after = [ "nss-user-lookup.target" ];
    wants = [ "nss-user-lookup.target" ];
    serviceConfig = {
      LoadCredential = [
        "cloudflare_token:${config.sops.secrets.cloudflare_api_token.path}"
      ];
    };
  };

  services.ddclient = {
    enable = true;
    protocol = "cloudflare";
    zone = cfg.cloudflare.zone;
    domains = [ cfg.ddns.route ];
    username = "token";
    passwordFile = "/run/credentials/ddclient.service/cloudflare_token";
    interval = "5min";
  };
}
