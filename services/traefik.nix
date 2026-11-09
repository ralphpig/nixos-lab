{
  cfg,
  config,
  ...
}:

{
  networking.firewall.allowedTCPPorts = [
    80
    443
    9090
  ];

  # Token is delivered via systemd credentials (not the Nix store).
  # lego reads the *_FILE variants; %d expands to the unit's credentials dir.
  systemd.services.traefik = {
    environment = {
      CLOUDFLARE_ZONE_API_TOKEN_FILE = "%d/cloudflare_token";
      CLOUDFLARE_DNS_API_TOKEN_FILE = "%d/cloudflare_token";
    };
    serviceConfig.LoadCredential = [
      "cloudflare_token:${config.sops.secrets.cloudflare_api_token.path}"
    ];
  };

  # If I need docker
  # systemd.services.traefik.serviceConfig.SupplementaryGroups = [ "podman" ];

  services.traefik = {
    enable = true;
    staticConfigOptions = {
      log.level = "INFO";
      accessLog = { };

      api = {
        dashboard = true;
        insecure = true;
      };
      entryPoints = {
        web.address = ":80";
        websecure.address = ":443";
        traefik.address = ":9090";
      };

      certificatesResolvers = {
        cloudflare.acme = {
          email = cfg.cloudflare.email;
          dnsChallenge = {
            provider = "cloudflare";
            propagation.delayBeforeChecks = 900; # 15 min to ensure propagation
            resolvers = [
              "1.1.1.1:53"
              "1.0.0.1:53"
            ];
          };
        };
      };

      # If I need docker
      # providers = {
      #   docker = {
      #     endpoint = "unix:///run/podman/podman.sock";
      #   };
      # };
    };

    dynamicConfigOptions = {
      http = {
        middlewares.https_redirect = {
          redirectScheme = {
            scheme = "https";
            permanent = true;
          };
        };
        serversTransports.skip_tls_transport = {
          insecureSkipVerify = true;
        };
      };

      # Traefik
      http.routers.traefik = {
        rule = "Host(`${cfg.traefik.route}`)";
        entryPoints = [ "websecure" ];
        service = "api@internal";
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };

      # Home Assistant
      http.routers.home_assistant = {
        rule = "Host(`${cfg.home_assistant.route}`)";
        entryPoints = [ "websecure" ];
        service = "home_assistant";
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };
      http.services.home_assistant = {
        loadBalancer = {
          servers = [
            { url = "http://127.0.0.1:8123"; }
          ];
        };
      };

      # Pihole
      http.routers.pihole = {
        rule = "Host(`${cfg.pihole.route}`)";
        entryPoints = [ "websecure" ];
        service = "pihole";
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };
      http.services.pihole = {
        loadBalancer = {
          servers = [
            { url = "http://127.0.0.1:9000"; }
          ];
        };
      };

      # n8n
      http.routers.n8n = {
        rule = "Host(`${cfg.n8n.route}`)";
        entryPoints = [ "websecure" ];
        service = "n8n";
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };
      http.services.n8n = {
        loadBalancer = {
          servers = [
            { url = "http://127.0.0.1:5678"; }
          ];
        };
      };

      # Truenas Proxy
      http.routers.proxy_truenas = {
        rule = "Host(`${cfg.nas.route}`)";
        service = "proxy_truenas";
        entryPoints = [ "websecure" ];
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };
      http.services.proxy_truenas = {
        loadBalancer = {
          servers = [
            { url = "http://${cfg.nas.ip}:81"; }
          ];
        };
      };

      # Unifi Proxy
      http.routers.proxy_unifi = {
        rule = "Host(`${cfg.unifi.route}`)";
        service = "proxy_unifi";
        entryPoints = [ "websecure" ];
        middlewares = [ "https_redirect" ];
        tls = {
          certResolver = "cloudflare";
        };
      };
      http.services.proxy_unifi = {
        loadBalancer = {
          serversTransport = "skip_tls_transport";
          servers = [
            { url = "https://${cfg.unifi.ip}"; }
          ];
        };
      };

      # Photo Gallery
      http.middlewares.obj-strip.stripPrefix.prefixes = [ "/obj" ];
      http.routers = {
        photo_gallery__api = {
          rule = "Host(`${cfg.photo_gallery.route}`) && PathPrefix(`/api`)";
          priority = 30;
          service = "photo_gallery__api";
          entryPoints = [ "websecure" ];
          middlewares = [ "https_redirect" ];
          tls = {
            certResolver = "cloudflare";
          };
        };
        photo_gallery__obj = {
          rule = "Host(`${cfg.photo_gallery.route}`) && PathPrefix(`/obj`)";
          priority = 20;
          service = "photo_gallery__obj";
          entryPoints = [ "websecure" ];
          middlewares = [
            "https_redirect"
            "obj-strip"
          ];
          tls = {
            certResolver = "cloudflare";
          };
        };
        photo_gallery__web = {
          rule = "Host(`${cfg.photo_gallery.route}`)";
          priority = 1;
          service = "photo_gallery__web";
          entryPoints = [ "websecure" ];
          middlewares = [ "https_redirect" ];
          tls = {
            certResolver = "cloudflare";
          };
        };
        photo_gallery__obj_mgmt = {
          rule = "Host(`${cfg.photo_gallery_cdn.route}`)";
          service = "photo_gallery__obj_mgmt";
          entryPoints = [ "websecure" ];
          middlewares = [ "https_redirect" ];
          tls = {
            certResolver = "cloudflare";
          };
        };
      };
      http.services = {
        photo_gallery__web = {
          loadBalancer = {
            servers = [ { url = "http://127.0.0.1:8100"; } ];
          };
        };
        photo_gallery__api = {
          loadBalancer = {
            servers = [ { url = "http://127.0.0.1:8101"; } ];
          };
        };
        photo_gallery__obj = {
          loadBalancer = {
            servers = [ { url = "http://127.0.0.1:8102"; } ];
          };
        };
        photo_gallery__obj_mgmt = {
          loadBalancer = {
            servers = [ { url = "http://127.0.0.1:8103"; } ];
          };
        };
      };
    };
  };

}
