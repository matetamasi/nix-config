{inputs, ...}: {
  flake.nixosConfigurations.raserei = inputs.nixpkgs-stable.lib.nixosSystem {
    system = "x86_64-linux";
    modules =
      (with inputs; [
        agenix.nixosModules.default
        disko.nixosModules.default
        home-manager-stable.nixosModules.home-manager
        impermanence.nixosModules.impermanence
        angrr.nixosModules.angrr
      ])
      ++ (with inputs.self.modules.raserei; [
        hardware-configuration
        disko
        ssh
        wireguard
        ddclient
        tailscale
        user-auth
      ])
      ++ (with inputs.self.modules.selfhosting; [
        caddy
        containers
        authelia
        headscale
        syncthing
      ])
      ++ (with inputs.self.modules.common; [
        cli
        gc
        git
        home-manager
        impermanence
        networking
        core
        nixvim
        secrets
        starship
        users
        zfs
        zsh
      ])
      ++ [
        ({config, ...}: {
          _module.args = {inherit inputs;};

          networking = {
            hostName = "raserei";
            hostId = "8d9adac9";
            nat = {
              enable = true;
              internalInterfaces = ["ve-+"];
              externalInterface = "eno1";
            };
            # Leave the container veth interfaces to nixos-containers
            networkmanager.unmanaged = ["interface-name:ve-*"];
          };
          features.impermanence.enable = false;

          system.stateVersion = "26.05";
          home-manager.users.${config.user.name}.home.stateVersion = "26.05";

          boot.loader = {
            systemd-boot.enable = true;
            efi.canTouchEfiVariables = true;
          };
        })
      ];
  };
}
