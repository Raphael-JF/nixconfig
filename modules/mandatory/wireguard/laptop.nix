{ lib, config, ... }:

let
  wg = import ./functions.nix { inherit config lib; };

  laptop = config.globals.laptop;
  desktop = config.globals.desktop;

  gamingPort = config.globals.ports.wg-desktop-gaming;
  homePort = config.globals.ports.wg-server-home;

  desktopKey = lib.strings.trim (
    builtins.readFile ../../../secrets/wireguard-keys/desktop-gaming.pub
  );

  desktopWindowsKey = lib.strings.trim (
    builtins.readFile ../../../secrets/wireguard-keys/desktop-gaming-windows.pub
  );

  serverKey = lib.strings.trim (
    builtins.readFile ../../../secrets/wireguard-keys/server-home.pub
  );
in
lib.mkMerge [
  (wg.mkNetworkManager {
    interface = "wg-gaming";
    privateKeySecret = "wg-gaming-private";
    autoconnect = false;

    peers = [
      {
        publicKey = desktopKey;
        endpoint = "${config.globals.server-url}:${toString gamingPort}";
        allowedIPs = [ "${desktop.wg-gaming-ip}/32" ];
        persistentKeepalive = 25;
      }
      {
        publicKey = desktopWindowsKey;
        endpoint = "${config.globals.server-url}:${toString gamingPort}";
        allowedIPs = [ "${desktop.wg-gaming-windows-ip}/32" ];
        persistentKeepalive = 25;
      }
    ];

    ipv4 = {
      method = "manual";
      address1 = "${laptop.wg-gaming-ip}/24";
      "never-default" = true;
    };

    # IPv6 is supported by the helper. Keep the existing profile behavior
    # until IPv6 tunnel addresses and peer AllowedIPs have been allocated.
    ipv6.method = "disabled";
  })

  (wg.mkNetworkManager {
    interface = "wg-home";
    privateKeySecret = "wg-home-private";
    autoconnect = false;

    wireguardOptions = {
      # NetworkManager creates policy routing for the IPv4 default route.
      "ip4-auto-default-route" = true;
    };

    peers = [
      {
        publicKey = serverKey;
        endpoint = "${config.globals.server-url}:${toString homePort}";
        allowedIPs = [ "0.0.0.0/0" ];
        persistentKeepalive = 25;
      }
    ];

    ipv4 = {
      method = "manual";
      address1 = "${laptop.wg-home-ip}/24";
      "never-default" = false;
      dns = "1.1.1.1;9.9.9.9;";
      dns-priority = -50;
    };

    # IPv6 is supported by the helper. Keep the existing profile behavior
    # until IPv6 tunnel addresses and peer AllowedIPs have been allocated.
    ipv6.method = "disabled";
  })

  {
    sops.secrets = {
      "wg-gaming-private" = {
        sopsFile = ../../../secrets/wireguard-keys/laptop-gaming.key;
        format = "binary";
      };

      "wg-home-private" = {
        sopsFile = ../../../secrets/wireguard-keys/laptop-home.key;
        format = "binary";
      };
    };

    networking.firewall.checkReversePath = "loose";
  }
]
