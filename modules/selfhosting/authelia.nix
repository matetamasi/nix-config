_: {
  flake.modules.selfhosting."authelia" = {
    config,
    lib,
    ...
  }: let
    inherit (config.selfhosting) subnet;
  in {
    age.secrets = let
      # Owned by authelia-main inside the container (fixed to UID/GID 380 below)
      secret = file: {
        inherit file;
        owner = "380";
        group = "380";
      };
    in {
      authelia-jwt-secret = secret ../../secrets/authelia-jwt-secret.age;
      authelia-session-secret = secret ../../secrets/authelia-session-secret.age;
      authelia-storage-encryption-key = secret ../../secrets/authelia-storage-encryption-key.age;
      authelia-oidc-hmac-secret = secret ../../secrets/authelia-oidc-hmac-secret.age;
      authelia-oidc-issuer-key = secret ../../secrets/authelia-oidc-issuer-key.age;
      authelia-users = secret ../../secrets/authelia-users.age;
      authelia-smtp = secret ../../secrets/authelia-smtp.age;
    };

    containers.authelia = {
      autoStart = true;
      privateNetwork = true;
      hostAddress = "${subnet}.2";
      localAddress = "${subnet}.3";

      bindMounts = let
        mount = name: {
          hostPath = config.age.secrets.${name}.path;
          isReadOnly = true;
        };
      in {
        "/run/agenix/authelia-jwt-secret" = mount "authelia-jwt-secret";
        "/run/agenix/authelia-session-secret" = mount "authelia-session-secret";
        "/run/agenix/authelia-storage-encryption-key" = mount "authelia-storage-encryption-key";
        "/run/agenix/authelia-oidc-hmac-secret" = mount "authelia-oidc-hmac-secret";
        "/run/agenix/authelia-oidc-issuer-key" = mount "authelia-oidc-issuer-key";
        "/run/agenix/authelia-users" = mount "authelia-users";
        "/run/agenix/authelia-smtp" = mount "authelia-smtp";
      };

      config = {lib, ...}: let
        stateDir = "/var/lib/authelia-main";
      in {
        system.stateVersion = "26.05";

        # Fixed so the bind-mounted secrets (owned by 380 on the host) are readable
        users.users.authelia-main.uid = 380;
        users.groups.authelia-main.gid = 380;

        # Fix DNS resolution inside container
        networking.useHostResolvConf = lib.mkForce false;
        services.resolved.enable = true;

        services.authelia.instances.main = {
          enable = true;
          settingsFiles = ["/run/agenix/authelia-smtp"];
          secrets = {
            jwtSecretFile = "/run/agenix/authelia-jwt-secret";
            sessionSecretFile = "/run/agenix/authelia-session-secret";
            storageEncryptionKeyFile = "/run/agenix/authelia-storage-encryption-key";
            oidcHmacSecretFile = "/run/agenix/authelia-oidc-hmac-secret";
            oidcIssuerPrivateKeyFile = "/run/agenix/authelia-oidc-issuer-key";
          };

          settings = {
            theme = "auto";
            default_2fa_method = "totp";
            log.level = "info";
            # Listen on all interfaces so host Caddy can reach it
            server.address = "tcp://0.0.0.0:9091/";

            totp.issuer = "tamasi.dev";
            webauthn.display_name = "Authelia";

            authentication_backend = {
              file = {
                path = "/run/agenix/authelia-users";
                watch = false;
              };
              password_reset.disable = true;
              password_change.disable = true;
            };

            session.cookies = [
              {
                domain = "tamasi.dev";
                authelia_url = "https://auth.tamasi.dev";
              }
            ];

            storage.local.path = "${stateDir}/db.sqlite3";

            notifier.smtp = {
              address = "submissions://smtp.mailbox.org:465";
              sender = "Authelia <auth-noreply@tamasi.dev>";
              identifier = "auth.tamasi.dev";
            };

            access_control = {
              default_policy = "deny";
              rules = [
                {
                  domain = "*.tamasi.dev";
                  policy = "two_factor";
                  subject = "group:admins";
                }
              ];
            };

            identity_providers.oidc = {
              authorization_policies.tailnet = {
                default_policy = "deny";
                rules = [
                  {
                    policy = "two_factor";
                    subject = "group:tailnet";
                  }
                ];
              };

              clients = [
                {
                  client_id = "headscale";
                  client_name = "Headscale";
                  client_secret = "$pbkdf2-sha512$310000$HIb10S3.DgcbAKRPq8cXwg$A8NvT/ltke7DVHoEtyYS1MobwH2BitNyQFZ2ihfajriel7OY3is5Mpr7Ky09pa1vwdSrer4ohA.0gR4ji9O9yA";
                  public = false;
                  authorization_policy = "tailnet";
                  require_pkce = true;
                  pkce_challenge_method = "S256";
                  redirect_uris = ["https://headscale.tamasi.dev/oidc/callback"];
                  scopes = ["openid" "profile" "email" "groups"];
                  response_types = ["code"];
                  grant_types = ["authorization_code"];
                  access_token_signed_response_alg = "none";
                  userinfo_signed_response_alg = "none";
                  token_endpoint_auth_method = "client_secret_basic";
                }
              ];
            };
          };
        };

        networking.firewall.allowedTCPPorts = [9091];
      };
    };
  };
}
