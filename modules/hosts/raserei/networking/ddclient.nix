_: {
  flake.modules.raserei."ddclient" = _: {
    # Prefer temporary ipv6 address
    # https://networkmanager.dev/docs/api/latest/settings-ipv6.html
    networking.networkmanager.connectionConfig."ipv6.ip6-privacy" = 2;

    services.ddclient = {
      enable = true;
      interval = "1min";
      protocol = "dyndns2";
      server = "update.dedyn.io";
      username = "tamasi.dev";
      passwordFile = "/home/matetamasi/tamasidev_token";
      domains = ["tamasi.dev"];
      usev4 = "webv4, webv4=checkipv4.dedyn.io";
      usev6 = "webv6, webv6=checkipv6.dedyn.io";
      extraConfig = "max-interval=1h"; # cache invalidation
    };
  };
}
