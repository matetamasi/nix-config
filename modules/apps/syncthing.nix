_: {
  flake.modules.common."syncthing" = {
    config,
    lib,
    ...
  }: let
    user = config.user.name;
    home = config.users.users.${user}.home;
  in {
    age.secrets = {
      syncthing-nixos-cert.file = ../../secrets/syncthing-nixos-cert.age;
      syncthing-nixos-key.file = ../../secrets/syncthing-nixos-key.age;
    };

    environment.persistence = lib.mkIf config.features.impermanence.enable {
      "/persist".users.${user}.directories = [".config/syncthing"];
    };

    networking.firewall.interfaces.tailscale0 = {
      allowedTCPPorts = [22000];
      allowedUDPPorts = [22000];
    };

    services.syncthing = {
      enable = true;
      inherit user;
      group = "users";
      dataDir = home;
      configDir = "${home}/.config/syncthing";
      cert = config.age.secrets.syncthing-nixos-cert.path;
      key = config.age.secrets.syncthing-nixos-key.path;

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

        devices.raserei = {
          id = "54DVFQQ-JRCDUOF-T67Z5G4-5NECGFW-TGF5ITT-JUIUNZC-A3A7HU2-DC67LQW";
          addresses = ["tcp://syncthing.ts.tamasi.dev:22000" "quic://syncthing.ts.tamasi.dev:22000"];
        };

        folders.Sync = {
          path = "${home}/Sync";
          devices = ["raserei"];
        };
      };
    };
  };
}
