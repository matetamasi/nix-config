_: {
  flake.modules.common."yubikey" = {pkgs, ...}: {
    services = {
      pcscd.enable = true;

      udev.packages = with pkgs; [
        yubikey-personalization # Deprecated, only udev rules
      ];
    };

    environment.systemPackages = with pkgs; [
      yubikey-manager
    ];
  };
}
