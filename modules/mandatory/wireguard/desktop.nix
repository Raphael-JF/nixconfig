{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  homePort = config.globals.ports.wg-server-home;
  gamingPort = config.globals.ports.wg-desktop-gaming;

  laptop = config.globals.laptop;
  iphone = config.globals.iphone;
  desktop = config.globals.desktop;
in
lib.mkMerge [
  (wg.mkWgQuick {
    interface = "wg-gaming";
    address = [ "${desktop.wg-gaming-ip}/24" ];
    privateKeySecret = "desktop-wg-gaming";
    listenPort = gamingPort;

    peers = [
      # laptop
      {
        publicKey = wg.pub ./keys/laptop-gaming.pub;
        allowedIPs = [ "${laptop.wg-gaming-ip}/32" ];
      }

      # iPhone 6s
      {
        publicKey = wg.pub ./keys/iphone-gaming.pub;
        allowedIPs = [ "${iphone.wg-gaming-ip}/32" ];
      }
    ];
  })

  (wg.mkNetworkManager {
    interface = "wg-home";
    privateKeySecret = "desktop-wg-home";

    peers = [
      {
        publicKey = wg.pub ./keys/server-home.pub;
        endpoint = "${config.globals.server-url}:${toString homePort}";
        allowedIPs = [ "0.0.0.0/0" "::/0" ]; # route all traffic through the server
        persistentKeepalive = 25;
      }
    ];

    ipv4 = {
      method = "manual";
      address1 = "${desktop.wg-home-ip}/24";
      "never-default" = false;
      dns = "${config.globals.server.wg-home-ip}"; #see adguard config
      dns-priority = -50;
      dns-search = "~.;"; # every doamin is searched trough this tunnel, thus to adguard
    };

    # IPv6 is supported by the helper. Keep the existing profile behavior
    # until IPv6 tunnel addresses and peer AllowedIPs have been allocated.
    ipv6 = {
      method = "manual";
      address1 = "fd00:100::4/64";
      never-default = false;
    };
  })

  {
    sops.secrets."desktop-wg-gaming" = {
      sopsFile = ./keys/desktop-gaming.key;
      format = "binary";
    };
    sops.secrets."desktop-wg-home" = {
      sopsFile = ./keys/desktop-home.key;
      format = "binary";
    };

    networking.firewall = {
      allowedUDPPorts = [ gamingPort ];

      interfaces.wg-gaming.allowedTCPPorts = [
        47984 47989 47990 48010
      ];

      interfaces.wg-gaming.allowedUDPPorts = [
        47998 47999 48000 48002 48010
      ];
    };

    # telling NetworkManager to ignore the wg-gaming interface so it doesn't try to manage it and break the connection
    networking.networkmanager.settings = {
      keyfile.unmanaged-devices = "interface-name:wg-gaming";
    };
  }
]
