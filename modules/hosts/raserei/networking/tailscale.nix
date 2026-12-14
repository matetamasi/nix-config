_: {
  flake.modules.raserei."tailscale" = _: {
    services.tailscale = {
      enable = true;
      openFirewall = true;
    };
  };
}
