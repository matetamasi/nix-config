_: {
  flake.modules.selfhosting."syncthing" = {config, ...}: let
    inherit (config.selfhosting) subnet;
    hostAddress = "${subnet}.6";
    localAddress = "${subnet}.7";
    dataDir = "/tank/syncthing";
    uid = toString config.ids.uids.syncthing;
    gid = toString config.ids.gids.syncthing;
  in {
    age.secrets = {
      syncthing-raserei-cert.file = ../../secrets/syncthing-raserei-cert.age;
      syncthing-raserei-key.file = ../../secrets/syncthing-raserei-key.age;
    };

    systemd.tmpfiles.rules = ["d ${dataDir} 0750 ${uid} ${gid} -"];

    containers.syncthing = {
      autoStart = true;
      privateNetwork = true;
      inherit hostAddress localAddress;
      enableTun = true;

      bindMounts = {
        "/var/lib/syncthing" = {
          hostPath = dataDir;
          isReadOnly = false;
        };
        "/run/agenix/syncthing-cert" = {
          hostPath = config.age.secrets.syncthing-raserei-cert.path;
          isReadOnly = true;
        };
        "/run/agenix/syncthing-key" = {
          hostPath = config.age.secrets.syncthing-raserei-key.path;
          isReadOnly = true;
        };
      };

      config = {lib, ...}: {
        system.stateVersion = "26.05";

        networking = {
          useHostResolvConf = lib.mkForce false;
          hosts.${hostAddress} = ["headscale.tamasi.dev"];

          firewall = {
            interfaces.tailscale0 = {
              allowedTCPPorts = [22000];
              allowedUDPPorts = [22000];
            };
            extraCommands = ''
              iptables -A nixos-fw -i eth0 -s ${hostAddress} -p tcp --dport 8384 -j nixos-fw-accept
            '';
          };
        };

        services = {
          resolved.enable = true;

          tailscale = {
            enable = true;
            openFirewall = true;
          };

          syncthing = {
            enable = true;
            cert = "/run/agenix/syncthing-cert";
            key = "/run/agenix/syncthing-key";
            guiAddress = "${localAddress}:8384";

            settings = {
              options = {
                listenAddresses = ["tcp://0.0.0.0:22000" "quic://0.0.0.0:22000"];
                globalAnnounceEnabled = false;
                localAnnounceEnabled = false;
                relaysEnabled = false;
                natEnabled = false;
                urAccepted = -1;
                crashReportingEnabled = false;
              };

              devices = {
                nixos = {
                  id = "LBGDZTC-3TPSJCX-T5QDK2C-HI54YD2-KYXCQCB-5H3WFXF-KZQV4YU-LNOVFQZ";
                  addresses = ["tcp://nixos.ts.tamasi.dev:22000" "quic://nixos.ts.tamasi.dev:22000"];
                };
                mamsi-valbann-8 = {
                  id = "IXH62WF-5F7VQYM-AUVU5MU-CUBLI3A-W4U72A5-T3N7KXB-J7QZMY3-TFRVNQP";
                  addresses = ["tcp://mamsi-valbann-8.ts.tamasi.dev:22000" "quic://mamsi-valbann-8.ts.tamasi.dev:22000"];
                };
              };

              folders.Sync = {
                path = "/var/lib/syncthing/Sync";
                devices = ["nixos" "mamsi-valbann-8"];
                versioning = {
                  type = "staggered";
                  params = {
                    maxAge = toString (365 * 24 * 60 * 60);
                    cleanInterval = "3600";
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
