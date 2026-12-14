_: {
  flake.modules.selfhosting."headscale" = {config, ...}: let
    inherit (config.selfhosting) subnet;
  in {
    age.secrets.headscale-oidc-client-secret = {
      file = ../../secrets/headscale-oidc-client-secret.age;
      # Owned by headscale inside the container (fixed to UID/GID 381 below)
      owner = "381";
      group = "381";
    };

    containers.headscale = {
      autoStart = true;
      privateNetwork = true;
      hostAddress = "${subnet}.4";
      localAddress = "${subnet}.5";

      bindMounts."/run/agenix/headscale-oidc-client-secret" = {
        hostPath = config.age.secrets.headscale-oidc-client-secret.path;
        isReadOnly = true;
      };

      config = {lib, ...}: {
        system.stateVersion = "26.05";

        # Fixed so the bind-mounted secret (owned by 381 on the host) is readable
        users.users.headscale.uid = 381;
        users.groups.headscale.gid = 381;

        networking = {
          useHostResolvConf = lib.mkForce false;
          hosts.${config.containers.headscale.hostAddress} = [
            "auth.tamasi.dev"
            "headscale.tamasi.dev"
          ];
          firewall.allowedTCPPorts = [8080];
        };

        services.resolved.enable = true;

        services.headscale = {
          enable = true;
          # Listen on all interfaces so host Caddy can reach it
          address = "0.0.0.0";
          port = 8080;
          settings = {
            server_url = "https://headscale.tamasi.dev";

            dns = {
              magic_dns = true;
              base_domain = "ts.tamasi.dev";
              override_local_dns = true;
              nameservers.global = [
                "9.9.9.9"
                "149.112.112.112"
                "2620:fe::fe"
                "2620:fe::9"
              ];
              extra_records = [
                {
                  name = "auth.tamasi.dev";
                  type = "A";
                  value = "100.64.0.1";
                }
              ];
            };

            oidc = {
              issuer = "https://auth.tamasi.dev";
              client_id = "headscale";
              client_secret_path = "/run/agenix/headscale-oidc-client-secret";
              scope = ["openid" "profile" "email" "groups"];
              pkce = {
                enabled = true;
                method = "S256";
              };
            };
          };
        };
      };
    };

    systemd.services."container@headscale" = {
      after = ["container@authelia.service" "caddy.service"];
      wants = ["container@authelia.service" "caddy.service"];
    };
  };
}
