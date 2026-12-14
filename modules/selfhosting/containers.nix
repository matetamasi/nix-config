_: {
  flake.modules.selfhosting."containers" = {lib, ...}: {
    options.selfhosting.subnet = lib.mkOption {
      type = lib.types.str;
      default = "192.168.100";
      description = "Base /24 subnet prefix for systemd-nspawn container veth pairs";
    };
  };
}
