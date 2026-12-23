_: {
  flake.modules.common."networking" = {
    config,
    lib,
    pkgs,
    ...
  }: {
    environment.persistence = lib.mkIf config.features.impermanence.enable {
      "/persist".directories = [
        "/etc/NetworkManager/system-connections"
        "/var/lib/tailscale"
      ];
    };

    networking = {
      networkmanager.enable = true;
      firewall.enable = true;
    };

    services.tailscale.enable = true;
  };
}
